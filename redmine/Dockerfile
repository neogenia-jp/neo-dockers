# Redmine 7.0 (公式イメージ) + 社内利用プラグイン
FROM redmine:7.0.4

# redmine_work_time: 0.4.2 以降の main (Redmine 6/7 の工数表示修正を含む) をコミット固定で取り込む
ARG WORK_TIME_REPO=https://github.com/tkusukawa/redmine_work_time.git
ARG WORK_TIME_REF=b3138b7ce865e0d9ffc2c2a32473ad00a2a8f6d1

# redmine_estimate_timelog: Redmine 7 対応版 (0.8.0) は git submodule (plugins/redmine_estimate_timelog)
#   git submodule update --init でチェックアウトしてからビルドする
COPY plugins/redmine_estimate_timelog /usr/src/redmine/plugins/redmine_estimate_timelog

# HACK: redmine_work_time の画面にパッチを当てる
#       - 更新ボタンを submit ボタンにする (Enter で更新でき、rails-ujs の disable_with で二度押しを防ぐ)
#       - 更新の POST 後はリダイレクトする (再読み込みによる工数の多重登録を防ぐ)
#       - ボタンにマウスを載せたらポインターを指の形にする
#       WORK_TIME_REF を更新するときは、パッチが当たることと上記の動作を確認する
COPY patches/ /tmp/patches/

RUN set -eux; \
    cd /usr/src/redmine/plugins; \
    \
    git init -q redmine_work_time; \
    git -C redmine_work_time fetch -q --depth 1 "$WORK_TIME_REPO" "$WORK_TIME_REF"; \
    git -C redmine_work_time checkout -q FETCH_HEAD; \
    git -C redmine_work_time apply /tmp/patches/work_time-form-submit.patch; \
    rm -rf redmine_work_time/.git /tmp/patches; \
    \
    chown -R redmine:redmine redmine_work_time redmine_estimate_timelog

# メール設定 (SES) は環境変数から読み込む
COPY --chown=redmine:redmine config/configuration.yml /usr/src/redmine/config/configuration.yml

ENV TZ=Asia/Tokyo \
    REDMINE_PLUGINS_MIGRATE=1
