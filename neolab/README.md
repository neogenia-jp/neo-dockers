# Neogenia ラボサイト

ベースイメージは [serversideup/php](https://serversideup.net/open-source/docker-php/) の `8.6-fpm-nginx-alpine` (nginx + PHP-FPM)。
非 root ユーザー (www-data) で動作するため、コンテナ内のポートは `80` ではなく `8080`。

## Docker

使い方

```
docker build -t neolab .
docker run -d -p 8080:8080 neolab
```

http://localhost:8080/ で確認できる。
