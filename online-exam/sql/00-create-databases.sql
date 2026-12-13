-- ============================================================
--  online-exam 建库脚本
--  作用：创建应用需要但当前缺失的两个数据库 auth / exam
--
--  执行身份：root（或具备 CREATE 权限的账号）
--  执行方式：客户端连上 127.0.0.1:3306 后，不需要先选中任何数据库，
--           直接对本文件“运行 SQL 文件”即可（Navicat / Workbench / DBeaver / HeidiSQL）
--
--  执行完之后，再按顺序导入表结构与初始数据：
--     在 auth 库中运行  sql/auth.sql
--     在 exam 库中运行  sql/exam.sql
--  顺序不能反：auth.sql / exam.sql 里只有建表语句，没有 CREATE DATABASE。
-- ============================================================

CREATE DATABASE IF NOT EXISTS `auth`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

CREATE DATABASE IF NOT EXISTS `exam`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

-- ----------------------------
-- 校验：正常情况下这里会返回两行（auth、exam）
-- ----------------------------
SELECT schema_name                AS `已存在的库`,
       default_character_set_name AS `字符集`
FROM information_schema.schemata
WHERE schema_name IN ('auth', 'exam')
ORDER BY schema_name;
