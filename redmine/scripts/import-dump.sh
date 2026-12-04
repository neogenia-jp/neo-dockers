#!/bin/bash
# 旧環境 (Redmine 4.1 / MySQL 5.7) のダンプと添付ファイルを新環境へ取り込む。
#
#   scripts/import-dump.sh <redmine_db_YYYYMMDD.sql.gz> [redmine_files_YYYYMMDD.tgz]
#
# 既存の DB は破棄される。何度でも繰り返し実行できる (リハーサル用)。
set -euo pipefail
cd "$(dirname "$0")/.."

DUMP=${1:?"usage: $0 <dump.sql.gz> [files.tgz]"}
FILES_TGZ=${2:-}
[ -f "$DUMP" ] || { echo "not found: $DUMP" >&2; exit 1; }

COMPOSE=(docker compose ${COMPOSE_FILES:-})
set -a; [ -f .env ] && . ./.env; set +a

echo "== stop redmine"
"${COMPOSE[@]}" stop redmine >/dev/null 2>&1 || true
"${COMPOSE[@]}" up -d db --wait

DB=("${COMPOSE[@]}" exec -T db mariadb -uroot -p"$DB_ROOT_PASSWORD")

echo "== recreate database (utf8mb4)"
"${DB[@]}" -e "DROP DATABASE IF EXISTS redmine; CREATE DATABASE redmine CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci; GRANT ALL ON redmine.* TO 'redmine'@'%';"

echo "== import dump (utf8 -> utf8mb4)"
# テーブル定義とセッション文字コードの行だけを書き換える (データ行には触れない)
gzip -dc "$DUMP" \
  | sed -E \
      -e 's/^(\) ENGINE=InnoDB.*DEFAULT CHARSET=)utf8;$/\1utf8mb4 COLLATE=utf8mb4_general_ci;/' \
      -e 's|^(/\*!40101 SET NAMES )utf8( \*/;)$|\1utf8mb4\2|' \
      -e 's|^(/\*!40101 SET character_set_client = )utf8( \*/;)$|\1utf8mb4\2|' \
  | "${DB[@]}" redmine

echo "== post-import cleanup"
"${DB[@]}" redmine < scripts/post-import.sql
if [ -n "${MAIL_FROM:-}" ]; then
  "${DB[@]}" redmine -e "UPDATE settings SET value='${MAIL_FROM//\'/}' WHERE name='mail_from';"
  echo "   mail_from -> $MAIL_FROM"
else
  echo "   (MAIL_FROM 未設定: 旧環境の mail_from のまま。SES 検証済みアドレスに要変更)"
fi

if [ -n "$FILES_TGZ" ]; then
  echo "== extract attachments"
  mkdir -p data/files
  tar xzf "$FILES_TGZ" -C data/files --strip-components=1
fi

echo "== start redmine (db:migrate / plugins:migrate run on startup)"
"${COMPOSE[@]}" up -d --build redmine
echo "done. ログ: docker compose logs -f redmine / 検証: scripts/verify.sh"
