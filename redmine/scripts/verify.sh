#!/bin/bash
# 旧環境で取得した baseline_YYYYMMDD.txt と、新環境の集計値を突き合わせる。
#
#   scripts/verify.sh [baseline_YYYYMMDD.txt]
set -euo pipefail
cd "$(dirname "$0")/.."
BASELINE=${1:-$(ls -1 baseline_*.txt | tail -1)}

COMPOSE=(docker compose ${COMPOSE_FILES:-})
set -a; [ -f .env ] && . ./.env; set +a

"${COMPOSE[@]}" exec -T db mariadb -uroot -p"$DB_ROOT_PASSWORD" -N redmine -e "
select 'users',count(*) from users union all select 'projects',count(*) from projects
union all select 'issues',count(*) from issues union all select 'journals',count(*) from journals
union all select 'time_entries',count(*) from time_entries union all select 'attachments',count(*) from attachments
union all select 'wiki_pages',count(*) from wiki_pages union all select 'wt_ticket_relays',count(*) from wt_ticket_relays;
select 'hours_total',round(sum(hours),2) from time_entries;
select date_format(spent_on,'%Y-%m') m, round(sum(hours),2) from time_entries group by m order by m;
select 'estimated_total',round(sum(estimated_hours),2) from issues;
" > /tmp/verify_new.txt

if diff <(tr -d '\r' < "$BASELINE") /tmp/verify_new.txt; then
  echo "OK: $BASELINE と一致 ($(wc -l < /tmp/verify_new.txt) 行)"
else
  echo "NG: 差分あり (< 旧環境 / > 新環境)" >&2; exit 1
fi
