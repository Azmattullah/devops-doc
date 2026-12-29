#!/usr/bin/env bash
#
# mongo_restore.sh - DELETE a MongoDB database in a Docker container and
#                    replace it with the contents of a dump file.
#
# Usage:
#   ./mongo_restore.sh -c <container> -d <database> -f <dump.archive.gz> [options]
#
#   -c  container name or ID (required)
#   -d  database to delete and restore (required)
#   -f  dump made by mongo_backup.sh, or by mongodump --archive --gzip (required)
#   -s  database name inside the dump, if different from -d
#   -o  folder for the safety backup (default: $HOME/mongo_backups/before_restore)
#   -S  skip the safety backup (not recommended)
#   -y  do not ask for confirmation
#   -n  dry run: check everything, change nothing
#   -h  show this help
#
# Login: uses the container's own MONGO_INITDB_ROOT_USERNAME / _PASSWORD
# (or _PASSWORD_FILE). To use another user, export these before running:
#   MONGO_USER, MONGO_PASS, MONGO_AUTH_DB (default: admin)

set -Eeuo pipefail
umask 077

CONTAINER="" DB="" DUMP="" SRC_DB=""
SAFETY_DIR="${HOME}/mongo_backups/before_restore"
SAFETY=1 ASSUME_YES=0 DRY_RUN=0
SAFETY_FILE="" TMP_FILE="" CHANGING=0

log() { printf '%s  %s\n' "$(date '+%F %T')" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
usage() { sed -n '3,22s/^# \{0,1\}//p' "$0"; }

on_exit() {
  if [[ -n "$TMP_FILE" ]]; then rm -f -- "$TMP_FILE"; fi
  if (( CHANGING )); then
    log "WARNING: stopped part-way. '$DB' may be missing or incomplete." >&2
    if [[ -n "$SAFETY_FILE" ]]; then
      log "To put the old data back, run:" >&2
      printf '  %q -c %q -d %q -f %q -S\n' "$0" "$CONTAINER" "$DB" "$SAFETY_FILE" >&2
    fi
  fi
}
trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

while getopts ':c:d:f:s:o:Synh' opt; do
  case "$opt" in
    c) CONTAINER=$OPTARG ;;
    d) DB=$OPTARG ;;
    f) DUMP=$OPTARG ;;
    s) SRC_DB=$OPTARG ;;
    o) SAFETY_DIR=$OPTARG ;;
    S) SAFETY=0 ;;
    y) ASSUME_YES=1 ;;
    n) DRY_RUN=1 ;;
    h) usage; exit 0 ;;
    :) die "-$OPTARG needs a value" ;;
    *) die "unknown option -$OPTARG (use -h for help)" ;;
  esac
done
shift $((OPTIND - 1))
(( $# == 0 )) || die "unexpected argument: $1"

# ---- code that runs inside the container ----
# Passwords go into private temporary files there, never onto a command line.
# shellcheck disable=SC2016
INNER='
set -eu
umask 077
action=$1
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
tmp=$(mktemp -d)
trap "rm -rf \"$tmp\"" EXIT
trap "exit 1" HUP INT TERM

# Quote a value as a double-quoted string (valid in both YAML and JavaScript)
quote() { printf "\"%s\"" "$(printf %s "$1" | sed "s/[\\\\\"]/\\\\&/g")"; }

run_js() {
  {
    if [ -n "$user" ]; then
      printf "if (!db.getSiblingDB(%s).auth(%s, %s)) throw new Error(\"login failed\");\n" \
        "$(quote "$MONGO_AUTH_DB")" "$(quote "$user")" "$(quote "$pass")"
    fi
    printf "var target = db.getSiblingDB(%s);\n%s\n" "$(quote "$TARGET_DB")" "$1"
  } > "$tmp/run.js"
  if command -v mongosh >/dev/null; then mongosh --quiet "$tmp/run.js"
  else mongo --quiet "$tmp/run.js"; fi
}

run_tool() {
  tool=$1; shift
  if [ -n "$user" ]; then
    printf "password: %s\n" "$(quote "$pass")" > "$tmp/config.yml"
    set -- "$@" "--username=$user" "--authenticationDatabase=$MONGO_AUTH_DB" \
      "--config=$tmp/config.yml"
  fi
  "$tool" "$@"
}

restore() {
  set -- "$@" --archive --gzip "--nsInclude=$SOURCE_DB.*"
  if [ "$SOURCE_DB" != "$TARGET_DB" ]; then
    set -- "$@" "--nsFrom=$SOURCE_DB.*" "--nsTo=$TARGET_DB.*"
  fi
  run_tool mongorestore "$@"
}

case $action in
  tools)   command -v mongodump && command -v mongorestore &&
             { command -v mongosh || command -v mongo; } ;;
  count)   run_js "print(\"COLLECTIONS=\" + target.getCollectionNames().length);" ;;
  drop)    run_js "var r = target.dropDatabase();
if (r.ok !== 1) throw new Error(\"drop failed: \" + JSON.stringify(r));" ;;
  dump)    run_tool mongodump --archive --gzip "--db=$TARGET_DB" ;;
  inspect) restore --dryRun -vv ;;
  restore) restore --stopOnError ;;
esac
'

in_container() {
  docker exec -i -e MONGO_USER -e MONGO_PASS -e MONGO_AUTH_DB \
    -e SOURCE_DB -e TARGET_DB "$CONTAINER" sh -c "$INNER" sh "$1"
}

count_collections() {
  local out
  out=$(in_container count </dev/null 2>&1) \
    || { printf '%s\n' "$out" >&2; return 1; }
  out=$(sed -n 's/^COLLECTIONS=\([0-9][0-9]*\).*/\1/p' <<<"$out")
  [[ -n "$out" ]] || return 1
  printf '%s\n' "$out"
}

# ---- checks: nothing is changed in this section ----
[[ -n "$CONTAINER" && -n "$DB" && -n "$DUMP" ]] \
  || { usage >&2; die "-c, -d and -f are all required"; }
SRC_DB=${SRC_DB:-$DB}
[[ "$CONTAINER" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*$ ]] || die "invalid container name"
for name in "$DB" "$SRC_DB"; do
  [[ "$name" =~ ^[A-Za-z0-9_-]+$ ]] || die "invalid database name '$name'"
  case "$name" in
    admin|config|local) die "refusing to touch the system database '$name'" ;;
  esac
done
[[ -f "$DUMP" && -r "$DUMP" ]] || die "cannot read dump file '$DUMP'"
gzip -t -- "$DUMP" 2>/dev/null || die "'$DUMP' is corrupt or not a gzip file"
command -v docker >/dev/null || die "docker is not installed or not in PATH"

export MONGO_USER="${MONGO_USER:-}" MONGO_PASS="${MONGO_PASS:-}"
export MONGO_AUTH_DB="${MONGO_AUTH_DB:-admin}" SOURCE_DB="$SRC_DB" TARGET_DB="$DB"

running=$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>&1) \
  || die "cannot inspect '$CONTAINER': $running"
[[ "$running" == "true" ]] || die "container '$CONTAINER' is not running"
in_container tools </dev/null >/dev/null \
  || die "'$CONTAINER' needs mongodump, mongorestore and mongosh (or mongo)"

# mongorestore reports success even when the dump lacks the requested database,
# so look inside the dump before deleting anything.
info=$(in_container inspect < "$DUMP" 2>&1) \
  || { printf '%s\n' "$info" >&2; die "mongorestore could not log in or could not read this dump (see above)"; }
# Some mongorestore versions print names inside backticks, so strip those.
in_dump=$(tr -d '`' <<<"$info" \
  | sed -n 's/.*archive prelude \([^.]*\)\..*/\1/p' | sort | uniq -c)
new_count=$(awk -v db="$SRC_DB" '$2 == db { print $1 }' <<<"$in_dump")
[[ -n "$new_count" ]] || die "'$SRC_DB' is not in this dump. It contains: $(
  awk '{ printf "%s ", $2 }' <<<"$in_dump")(use -s to pick one)"

old_count=$(count_collections) || die "cannot log in to MongoDB or read '$DB'"

log "Container : $CONTAINER"
log "Dump file : $DUMP"
log "Will DELETE  database '$DB' ($old_count collections)"
log "Will RESTORE '$SRC_DB' from the dump into '$DB' ($new_count collections)"

if (( DRY_RUN )); then
  log "DRY RUN: all checks passed, nothing was changed"
  exit 0
fi

if (( ! ASSUME_YES )); then
  [[ -t 0 ]] || die "no terminal to confirm on; use -y to run unattended"
  read -r -p "Type the database name ('$DB') to continue: " answer
  [[ "$answer" == "$DB" ]] || die "name did not match; nothing was changed"
fi

# ---- safety backup ----
if (( SAFETY && old_count > 0 )); then
  mkdir -p -- "$SAFETY_DIR"
  SAFETY_DIR=$(cd -- "$SAFETY_DIR" && pwd)
  TMP_FILE=$(mktemp "${SAFETY_DIR}/.safety_XXXXXX")
  log "Taking a safety backup of the current '$DB'"
  in_container dump </dev/null > "$TMP_FILE" \
    || die "safety backup failed; nothing was changed"
  { [[ -s "$TMP_FILE" ]] && gzip -t < "$TMP_FILE"; } \
    || die "safety backup is not valid; nothing was changed"
  SAFETY_FILE="${SAFETY_DIR}/before_restore__${CONTAINER}__${DB}__$(date '+%Y%m%d_%H%M%S').archive.gz"
  mv -- "$TMP_FILE" "$SAFETY_FILE"
  TMP_FILE=""
  log "Safety backup: $SAFETY_FILE"
fi

# ---- delete and restore ----
CHANGING=1
log "Deleting '$DB'"
in_container drop </dev/null >/dev/null || die "could not delete '$DB'"
log "Restoring '$DB'"
in_container restore < "$DUMP" || die "restore failed"

final_count=$(count_collections) || die "could not check the restored database"
(( final_count >= new_count )) \
  || die "expected $new_count collections but found $final_count"
CHANGING=0
log "Done: '$DB' now has $final_count collections"
if [[ -n "$SAFETY_FILE" ]]; then
  log "Old data is kept in $SAFETY_FILE - delete it when you no longer need it"
fi
