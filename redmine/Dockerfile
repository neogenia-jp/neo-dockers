# Redmine 7.0 (公式イメージ) + 社内利用プラグイン
FROM redmine:7.0.4

# 社内利用プラグイン: Redmine 7 に対応したフォークを git submodule (plugins/ 配下) で管理する
#   git submodule update --init でチェックアウトしてからビルドする
COPY --chown=redmine:redmine plugins/redmine_work_time /usr/src/redmine/plugins/redmine_work_time
COPY --chown=redmine:redmine plugins/redmine_estimate_timelog /usr/src/redmine/plugins/redmine_estimate_timelog

# メール設定 (SES) は環境変数から読み込む
COPY --chown=redmine:redmine config/configuration.yml /usr/src/redmine/config/configuration.yml

ENV TZ=Asia/Tokyo \
    REDMINE_PLUGINS_MIGRATE=1
