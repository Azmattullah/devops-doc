#!/usr/bin/env bash
#
# mongo_backup.sh - back up a MongoDB database running in a Docker container.
#
# Usage:
#   ./mongo_backup.sh -c <container> [-d <database>] [-o <dir>] [-k <days>] [-n]
#
#   -c  container name or ID (required)
#   -d  database to back up (default: all databases)
#   -o  backup folder on the host (default: $HOME/mongo_backups)
#   -k  delete this script's backups older than this many days
#       (default: 7, 0 = keep everything)
#   -n  dry run: show what would happen, change nothing
#   -h  show this help
#
# Login: uses the container's own MONGO_INITDB_ROOT_USERNAME / _PASSWORD
# (or _PASSWORD_FILE). To use another user, export these before running:
#   MONGO_USER, MONGO_PASS, MONGO_AUTH_DB (default: admin)
# If no user is found, it connects without a login.

set -Eeuo pipefail
umask 077   # backups are readable only by the user who runs this

CONTAINER=""
DB=""
OUT_DIR="${HOME}/mongo_backups"
KEEP_DAYS=7
DRY_RUN=0
TMP_FILE=""

log() { printf '%s  %s\n' "$(date '+%F %T')" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
usage() { sed -n '3,20s/^# \{0,1\}//p' "$0"; }
cleanup() { if [[ -n "$TMP_FILE" ]]; then rm -f -- "$TMP_FILE"; fi; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

while getopts ':c:d:o:k:nh' opt; do
  case "$opt" in
    c) CONTAINER=$OPTARG ;;
    d) DB=$OPTARG ;;
    o) OUT_DIR=$OPTARG ;;
    k) KEEP_DAYS=$OPTARG ;;
    n) DRY_RUN=1 ;;
    h) usage; exit 0 ;;
    :) die "-$OPTARG needs a value" ;;
    *) die "unknown option -$OPTARG (use -h for help)" ;;
  esac
done

# ---- checks ----
[[ -n "$CONTAINER" ]] || { usage >&2; die "container name is required (-c)"; }
[[ "$KEEP_DAYS" =~ ^[0-9]+$ ]] || die "-k must be a whole number"
KEEP_DAYS=$((10#$KEEP_DAYS))
[[ "$CONTAINER" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || die "invalid container name"
[[ -z "$DB" || "$DB" =~ ^[A-Za-z0-9_-]+$ ]] || die "invalid database name"
command -v docker >/dev/null || die "docker is not installed or not in PATH"

running=$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>&1) \
  || die "cannot inspect '$CONTAINER': $running"
[[ "$running" == "true" ]] || die "container '$CONTAINER' is not running"
docker exec "$CONTAINER" sh -c 'command -v mongodump' >/dev/null \
  || die "mongodump is not available in '$CONTAINER'"

PREFIX="mongo__${CONTAINER}__${DB:-ALL}__"
FINAL="${OUT_DIR}/${PREFIX}$(date '+%Y%m%d_%H%M%S').archive.gz"

# Old backups: only files with this container + database prefix
old_backups() {
  find "$OUT_DIR" -maxdepth 1 -type f -name "${PREFIX}*.archive.gz" \
    -mmin "+$((KEEP_DAYS * 1440))" "$@"
}

if (( DRY_RUN )); then
  log "DRY RUN: would back up '${DB:-all databases}' from '$CONTAINER' to $FINAL"
  if (( KEEP_DAYS > 0 )) && [[ -d "$OUT_DIR" ]]; then
    log "DRY RUN: would delete these backups older than $KEEP_DAYS days:"
    old_backups -print
  fi
  exit 0
fi

mkdir -p -- "$OUT_DIR"
TMP_FILE=$(mktemp "${OUT_DIR}/.${PREFIX}XXXXXX")

# ---- backup ----
# The password goes to mongodump through a private temporary file inside the
# container, so it never appears in a process list.
export MONGO_USER="${MONGO_USER:-}" MONGO_PASS="${MONGO_PASS:-}"
export MONGO_AUTH_DB="${MONGO_AUTH_DB:-admin}" BACKUP_DB="$DB"

log "Backing up '${DB:-all databases}' from '$CONTAINER'"
docker exec -e MONGO_USER -e MONGO_PASS -e MONGO_AUTH_DB -e BACKUP_DB \
  "$CONTAINER" sh -c '
    set -eu
    umask 077
    user=$MONGO_USER
    pass=$MONGO_PASS
    if [ -z "$user" ]; then
      user=${MONGO_INITDB_ROOT_USERNAME:-}
      pass=${MONGO_INITDB_ROOT_PASSWORD:-}
      if [ -z "$user" ] && [ -n "${MONGO_INITDB_ROOT_USERNAME_FILE:-}" ]; then
        user=$(cat "$MONGO_INITDB_ROOT_USERNAME_FILE")
      fi
      if [ -z "$pass" ] && [ -n "${MONGO_INITDB_ROOT_PASSWORD_FILE:-}" ]; then
        pass=$(cat "$MONGO_INITDB_ROOT_PASSWORD_FILE")
      fi
    fi

    set -- --archive --gzip
    if [ -n "$BACKUP_DB" ]; then set -- "$@" "--db=$BACKUP_DB"; fi
    if [ -n "$user" ]; then
      cfg=$(mktemp)
      trap "rm -f \"$cfg\"" EXIT
      trap "exit 1" HUP INT TERM
      q="'\''"
      printf "password: %s%s%s\n" "$q" \
        "$(printf %s "$pass" | sed "s/$q/$q$q/g")" "$q" > "$cfg"
      set -- "$@" "--username=$user" \
        "--authenticationDatabase=$MONGO_AUTH_DB" "--config=$cfg"
    fi
    mongodump "$@"
  ' > "$TMP_FILE" || die "mongodump failed; no backup was saved"

# ---- verify, then give it its final name ----
[[ -s "$TMP_FILE" ]] || die "backup file is empty"
gzip -t "$TMP_FILE" || die "backup file is corrupt"
mv -- "$TMP_FILE" "$FINAL"
TMP_FILE=""
log "Saved $FINAL ($(du -h -- "$FINAL" | cut -f1))"

# ---- delete old backups (only reached after a good backup) ----
if (( KEEP_DAYS > 0 )); then
  log "Removing backups older than $KEEP_DAYS days"
  old_backups -print -delete
fi
log "Done"
