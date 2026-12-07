#!/bin/bash
# DB ダンプと添付ファイルを backup/ に取得する (曜日ごとに上書き)。cron から呼べる。
#   scripts/backup.sh
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a

DIR=backup/$(date +%a)
mkdir -p "$DIR"

docker compose exec -T db mariadb-dump -uroot -p"$DB_ROOT_PASSWORD" \
  --single-transaction --skip-lock-tables --hex-blob --default-character-set=utf8mb4 redmine \
  | gzip -c > "$DIR/redmine_db.sql.gz"
tar czf "$DIR/redmine_files.tgz" -C data files
echo "backup done: $DIR"
