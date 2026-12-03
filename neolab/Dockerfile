FROM serversideup/php:8.6-fpm-nginx-alpine

# ドキュメントルートを htdocs/ の配置先に合わせる (デフォルトは /var/www/html/public)
ENV NGINX_WEBROOT=/var/www/html

COPY --chown=www-data:www-data htdocs /var/www/html/
