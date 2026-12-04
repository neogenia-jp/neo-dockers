-- 旧環境 (Redmine 4.1 / MySQL 5.7) のダンプ取り込み直後に実行する整理 SQL。
-- 実行後に Redmine を起動すると db:migrate / plugins:migrate が走る。

-- redmine_code_review を廃止
DROP TABLE IF EXISTS code_review_assignments, code_review_project_settings,
                     code_review_user_settings, code_reviews;
DELETE FROM schema_migrations WHERE version LIKE '%-redmine_code_review';
DELETE FROM settings          WHERE name = 'plugin_redmine_code_review';
DELETE FROM enabled_modules   WHERE name = 'code_review';

-- Mercurial 連携を廃止 (旧環境のリポジトリは Mercurial 3件のみ)
DELETE FROM changesets_issues;
DELETE FROM changes;
DELETE FROM changeset_parents;
DELETE FROM changesets;
DELETE FROM repositories;
DELETE FROM enabled_modules WHERE name = 'repository';
UPDATE settings SET value = CONCAT('---', CHAR(10), '- Subversion', CHAR(10), '- Git', CHAR(10))
 WHERE name = 'enabled_scm';

-- redmine_work_time の設定: 旧 Rails の ActionController::Parameters 形式の YAML を
-- 通常の Hash に変換する (新しい Rails では読み込めないため)
UPDATE settings
   SET value = CONCAT('---', CHAR(10), 'show_account_menu: ''true''', CHAR(10))
 WHERE name = 'plugin_redmine_work_time'
   AND value LIKE '%ActionController::Parameters%'
   AND value LIKE '%show_account_menu: ''true''%'
   AND value NOT LIKE '%show_account_menu: ''false''%';

-- 時間の表示形式: Redmine 5 以降の既定は「時:分」(minutes)。旧環境と同じ小数表示 (decimal) にする
DELETE FROM settings WHERE name = 'timespan_format';
INSERT INTO settings (name, value, updated_on) VALUES ('timespan_format', 'decimal', NOW());
