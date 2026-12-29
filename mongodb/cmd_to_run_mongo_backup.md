
## Command To Run **mongo_backup.sh** Script.

This mongo_backup.sh Script is use to take a backup of dockerize mongodb database.

```
chmod +x mongo_backup.sh
docker ps                                        # find your container name

./mongo_backup.sh -c my_mongo -d mydb -n         # dry run, changes nothing
./mongo_backup.sh -c my_mongo -d mydb            # back up one database
./mongo_backup.sh -c my_mongo -o /backups -k 14  # all databases, keep 14 days
```

* Here `-c my_mongo` is container name.
* And `-d mydb` is database name.

## Restore a backup

This restores into a separate database called mydb_test, so your live data isn't touched:

```
docker exec -i my_mongo sh -c 'mongorestore --archive --gzip \
  -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" \
  --authenticationDatabase admin \
  --nsInclude="mydb.*" --nsFrom="mydb.*" --nsTo="mydb_test.*"' < /path/to/backup.archive.gz
```
If your MongoDB has no login, leave out the -u, -p and --authenticationDatabase options. Do this test once, because it's the only real proof that a backup works.