# Commands to take a Backup of MySQL Database.

## Cmd to take a backup of mysql databases from Dockerize Mysql Container.

**1. Take the dump of One database:**
```
docker exec mysql_container_name sh -c 'exec mysqldump -u user_name -p --single-transaction --routines --triggers --events database_name' > database_name_$(date +%F).sql
```

**2. Take the dump of All database:**
```
docker exec mysql_container_name sh -c 'exec mysqldump -u user_name -p --single-transaction --routines --triggers --events --all-databases' > all_$(date +%F).sql
```

**3. Compressed, for a large database:**
```
docker exec mysql_container_name sh -c 'exec mysqldump -u user_name -p --single-transaction --routines --triggers --events database_name' | gzip > database_name_$(date +%F).sql.gz
```

**4. To Restore the database into Dockerize Mysql Container:**
```
docker exec mysql_container_name sh -c 'exec mysql -u user_name -p -e "CREATE DATABASE IF NOT EXISTS database_name"'

docker exec -i mysql_container_name sh -c 'exec mysql -u user_name -p database_name' < database_name_2026-12-31.sql
```


## Cmd to take a backup of local mysql databases from localhost.
