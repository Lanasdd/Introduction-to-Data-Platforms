#!/bin/bash
set -e

TEAM="team10"
SRC="/srv/gpfdist/taxi_small.csv"
DIR="/srv/gpfdist/${TEAM}"
CSV="${DIR}/taxi_small.csv"
SQL="$HOME/hw6.sql"

source /usr/cloudberry-db/cloudberry-env.sh
export PGHOST=team-05-nn PGPORT=5432 PGDATABASE=idp PGUSER="$TEAM"

echo "копирование csv"
cp "$SRC" "$CSV"
ls -lh "$CSV"
echo "строк в файле без заголовка $(( $(wc -l < "$CSV") - 1 ))"

echo "загрузка и запросы"
psql -X -v ON_ERROR_STOP=1 -f "$SQL"

echo "удаление csv"
rm -f "$CSV"
ls -la "$DIR"
