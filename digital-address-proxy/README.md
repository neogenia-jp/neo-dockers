# 郵便番号・デジタルアドレス検索APIプロキシサーバー

## 概要

日本郵政が提供する郵便番号検索APIと、デジタルアドレス検索APIをプロキシサーバーとして提供します。
JavaScriptの `AJAX` や `fetch` を使って、簡単に郵便番号やデジタルアドレスを検索できます。

## イメージ作成方法

```shell
cd digital-address-proxy
./build.sh

# または手動でビルド
docker build -t neogenia/digital-address-proxy ./docker/
```

## 事前準備

日本郵政の郵便番号・デジタルアドレス for BIZ のアカウントを取得してください。
[郵便番号・デジタルアドレス for BIZ](https://guide-biz.da.pf.japanpost.jp/api/)

システムリスト → 新規登録 で、以下の情報を入力してください。
- システム名: 任意
- URL: このプロキシAPIをホストするサーバーのURL
- 利用システムの固定IPアドレス: **127.0.0.1**

登録後に表示される「クライアントID」と「クライアントシークレット」を、`credentials.json` というファイルに記載してください。
特にクライアントシークレットはこの画面でしか表示されないので、注意してください。
`grant_type` は `client_credentials` のままでOKです。
```json
{
  "grant_type": "client_credentials",
  "client_id": "your-client_id",
  "secret_key": "your-secret_key"
}
```

`credentials.json` のサンプルは `resources/credentials.json` にありますので参考にしてください。

## 起動方法

以下は docker-compose を使った起動方法です。

`credentials.json` が（`docker-compose.yml` から見て） `./config/credentials.json` に置いてある場合、
以下のように bindマウントを記述してください。

```yaml
# docker-compose.yml
version: "3.3"

services:
  digital_address_proxy:
    container_name: digital-address-proxy
    image: neogenia/digital-address-proxy:20261203
    ports:
      - "80:80"
    volumes:
      - type: bind
        source: ./config/credentials.json  # ここに相対ファイルパスを書く
        target: /var/credentials.json
        read_only: true
    environment:
      CREDENTIALS_FILE_PATH: /var/credentials.json
      X_API_KEY            : 任意の文字列
```

`source` には、事前準備で作成した `credentials.json` へのパスを、
docker-compose.yml ファイルのあるディレクトリからの相対パスまたは絶対パスで指定してください。
環境変数 `CREDENTIALS_FILE_PATH` には、コンテナ内でのパス（`target` と同じ値）を指定してください。
環境変数 `X_API_KEY` は任意の文字列で、固定のAPIキーとして利用します。
クライアント側とAPIキーを合わせて設定してください。UUIDなどを設定してもよいでしょう。
