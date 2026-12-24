# Redmine (Neogenia 社内用)

Redmine 7.0 + MariaDB の docker compose 構成。

| 構成要素 | 内容 |
|---|---|
| redmine | 公式 `redmine:7.0.4` ベース。プラグインを組み込んだイメージを `Dockerfile` でビルド |
| db | `mariadb:11.4` (utf8mb4 / `utf8mb4_general_ci`) |
| メール | Amazon SES (SMTP) |
| HTTPS | EzGate (社内リバースプロキシ) が終端。EzGate 側がこの構成の docker network (`redmine_default`) に参加する |

## プラグイン

| プラグイン | 取得元 | 備考 |
|---|---|---|
| redmine_work_time | tkusukawa/redmine_work_time (コミット固定) | Redmine 6.0 / 6.1 / 7.0 の CI あり。バージョンは `Dockerfile` の `WORK_TIME_REF`。`patches/work_time-form-submit.patch` を適用 (更新ボタンを Enter で押せるようにし、二度押しと再読み込みによる多重登録を防ぐ。ボタンのポインターを指の形にする) |
| redmine_estimate_timelog | [lobin-z0x50/redmine_estimate_timelog](https://github.com/lobin-z0x50/redmine_estimate_timelog) (git submodule: `plugins/redmine_estimate_timelog`) | upstream (toritori0318) の 0.7.0 をベースに Redmine 7 対応した 0.8.0 |

`redmine_code_review` と Mercurial 連携は廃止した (移行時に DB から削除)。

### estimate_timelog (fork) の更新

プラグインは git submodule として管理する。修正するときは submodule 内でコミット・push し、
このリポジトリ側で submodule のポインタ更新をコミットする。

```bash
cd plugins/redmine_estimate_timelog
# 修正 → git commit → git push origin master
cd ../..
git add plugins/redmine_estimate_timelog && git commit -m "chore: estimate_timelog を更新"
```

0.8.0 での Redmine 7 対応内容: `unloadable` の削除 / `ARCondition` → `ArCondition` (Zeitwerk 対応) /
`User#rss_key` → `atom_key` / `FCSV` → `Redmine::Export::CSV` / `find(:all)` → `all`。

## セットアップ

```bash
git submodule update --init redmine/plugins/redmine_estimate_timelog   # clone 直後に 1 回 (リポジトリのルートで)
cp .env.example .env     # パスワード・SECRET_KEY_BASE・SES 認証情報を設定
docker compose up -d --build
```

- `redmine` サービスの 3000 番は、ホストには公開しない。EzGate 側が、この構成の docker network
  `redmine_default` に参加して `http://redmine:3000` へプロキシする。
  EzGate の compose 側の例:

  ```yaml
  services:
    ezgate:
      networks: [default, redmine]
  networks:
    redmine:
      external: true
      name: redmine_default
  ```
  (`docker compose up -d` で Redmine 側を先に起動して network を作っておく)
- ローカル検証では `docker compose -f compose.yaml -f compose.local.yaml up -d` で `localhost:3000` に公開できる
。
  `scripts/*.sh` でも同じ構成を使うときは `COMPOSE_FILES="-f compose.yaml -f compose.local.yaml" scripts/import-dump.sh ...` と環境変数を付ける。
- 起動時に `db:migrate` と `redmine:plugins:migrate` が自動実行される。

### SES

`.env` の `SES_SMTP_*` を設定する。SES コンソールで発行した **SMTP 認証情報**を使う (IAM アクセスキーそのものではない)。
未設定の場合はメールを送信しない (`delivery_method: :test`)。
Redmine の「メール送信元」は DB の設定値なので、SES で検証済みのアドレスにする
(`MAIL_FROM` を設定して取り込むか、管理画面 → 設定 → メール通知で変更)。

## 旧環境 (Redmine 4.1 / MySQL 5.7) からの移行

### 1. 旧VPSでデータを取得する

```bash
C=redmine
docker exec $C bash -c 'mysqldump --single-transaction --skip-lock-tables --default-character-set=utf8 --hex-blob -R redmine | gzip -c' > redmine_db_$(date +%Y%m%d).sql.gz
docker exec $C tar czf - -C /usr/share/redmine files > redmine_files_$(date +%Y%m%d).tgz
# 突き合わせ用の集計値 (scripts/verify.sh の SQL と同じもの) を baseline_YYYYMMDD.txt に保存する
```

baseline の取得 SQL は `scripts/verify.sh` を参照。取得した 3 ファイルをこのディレクトリに置く
(`*.sql.gz` `*.tgz` `baseline_*.txt` は git 管理外)。

### 2. 新環境へ取り込む

```bash
scripts/import-dump.sh redmine_db_YYYYMMDD.sql.gz redmine_files_YYYYMMDD.tgz
scripts/verify.sh        # 旧環境の集計値と一致することを確認
```

`import-dump.sh` は DB を作り直すので **何度でも繰り返せる** (リハーサル用)。処理内容:

1. DB を `utf8mb4` で作り直し、ダンプを取り込む (`utf8` → `utf8mb4` / `utf8mb4_general_ci` に変換)
2. `scripts/post-import.sql` で整理
   - code_review のテーブル・設定を削除
   - Mercurial のリポジトリ・changesets を削除
   - `plugin_redmine_work_time` の設定を、新しい Rails で読める YAML に変換
   - 時間の表示形式を旧環境と同じ小数表示 (`timespan_format = decimal`) に設定 (Redmine 7 の既定は「時:分」)
3. 添付ファイルを `data/files/` に展開
4. Redmine を起動 (4.1 → 7.0 の `db:migrate` が走る)

### 3. 本番切替

1. 新環境でリハーサルし、画面 (工数入力・work_time の集計・estimate_timelog のレポート) を旧環境と見比べる
2. 旧環境の Redmine を停止 (書き込みを止める)
3. 手順 1 → 2 を最終データで再実行
4. EzGate の向き先を新環境に切り替える。旧環境はしばらく残す

### 旧環境との表示上の差異 (想定内)

- 時間の表示形式は `timespan_format = decimal` で旧環境と同じ小数表示にしている。
- work_time の月間集計の合計は、旧環境と **±0.01〜0.05h 程度ずれる**ことがある
  (例: 2026-11 の前田の合計 旧 167.18 → 新 167.13)。
  Redmine 6 以降は工数を分単位の有理数で保持し、work_time は「正確な合計を丸めて表示」する。
  旧環境は「1件ごとに小数2桁へ丸めてから合計」していた。DB 上の工数の合計・件数は一致しており
  (`scripts/verify.sh`)、estimate_timelog と標準の作業時間レポートは旧環境と完全に一致する。

## 運用

```bash
docker compose logs -f redmine
scripts/backup.sh                       # backup/<曜日>/ に DB と添付を取得 (cron 向き)
docker compose pull db && docker compose up -d --build   # 更新
```

Redmine のバージョンを上げるときは `Dockerfile` の `FROM` と `compose.yaml` の image タグを更新し、
`scripts/backup.sh` で退避してから `docker compose up -d --build`。プラグインの対応状況は事前に確認する。

## 補助ツール

`time_aggr_tool/aggr.rb`: Redmine から出力した CSV (チケット・工数) を集計する。使い方はスクリプト冒頭を参照。
