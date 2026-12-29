## Command To Run **mongo_restore.sh** Script.

This script `mongo_restore.sh`, which deletes the database you name and restores your dump file in its place.

```
chmod +x mongo_restore.sh

# dry run: checks everything, changes nothing
./mongo_restore.sh -c my_mongo -d mydb -f /path/to/dump.archive.gz -n

# delete mydb and restore the dump
./mongo_restore.sh -c my_mongo -d mydb -f /path/to/dump.archive.gz

# the database has a different name inside the dump
./mongo_restore.sh -c my_mongo -d mydb_staging -s mydb -f /path/to/dump.archive.gz
```

* Here `-c my_mongo` is container name.
* And `-d mydb` is database name.

**What it does**

1. **Checks first:** it confirms that the dump isn't corrupt, contains your database, and that the login works.
2. **Asks you to confirm:** you have to type the database name. -y skips this for unattended runs.
3. **Takes a safety backup:** it saves the current database to ~/mongo_backups/before_restore.
4. **Deletes, restores and checks:** at the end it compares the number of collections with the dump.

## Option 2: cmd to **mongo_restore.sh**

### Do the dry run:
```
./mongo_restore.sh -c mongodb -d pmt_db -f ~/Downloads/mongodb_backup_2026-12-18_11-29-16.archive.gz -n
```
### If it says "all checks passed", run it for real by removing -n:
```
./mongo_restore.sh -c mongodb -d pmt_db -f ~/Downloads/mongodb_backup_2026-12-18_11-29-16.archive.gz
```