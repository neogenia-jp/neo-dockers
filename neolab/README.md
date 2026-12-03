# Neogenia ラボサイト

PHP 公式イメージ [`php:8.6-apache`](https://hub.docker.com/_/php) (Apache + PHP) で、`htdocs/` を配信する静的寄りのサイトです。
独自のイメージはビルドせず、`docker-compose.yml` で `htdocs/` をコンテナにボリュームマウントして動かします。

## 構成

```
neolab/
├── docker-compose.yml
└── htdocs/            # ドキュメントルート (コンテナの /var/www/html に読み取り専用でマウント)
```

## 起動方法

このリポジトリを clone したサーバー上で、`neolab/` ディレクトリに移動して実行します。

```shell
cd neolab
docker compose up -d
```

http://localhost:8080/ で確認できます。

ホスト側のポートを変更する場合は、環境変数 `NEOLAB_PORT` を指定してください。
(例: 本番で 80 番ポートを使う場合)

```shell
NEOLAB_PORT=80 docker compose up -d
```

毎回指定したくない場合は、`neolab/` 直下に `.env` ファイルを作成し、`NEOLAB_PORT=80` と書いておけば有効になります。

## 運用

### コンテンツを更新する

`htdocs/` はコンテナにマウントされているため、ファイルを更新すればそのまま反映されます。
イメージの再ビルドやコンテナの再起動は不要です。

```shell
git pull
```

### ベースイメージ (PHP / Apache) を更新する

脆弱性対応などでベースイメージを更新するときは、最新のイメージを取得してコンテナを作り直します。

```shell
docker compose pull
docker compose up -d
```

PHP のバージョンを変える場合は、`docker-compose.yml` の `image:` のタグを変更してください。

### 停止・削除

```shell
docker compose down
```

### ログ確認

```shell
docker compose logs -f
```
