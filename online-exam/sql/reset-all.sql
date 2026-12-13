-- ============================================================
--  online-exam 一键重置：删除并重建本项目的两个数据库
--
--  只影响 `auth` 和 `exam` 两个库，
--  不会触碰 mysql / sys / information_schema / performance_schema
--  也不会影响这台 MySQL 上的其他业务库。
--
--  执行身份：root
--  执行方式：客户端连上 127.0.0.1:3306，不需要选中任何库，直接运行本文件
--
--  执行完必须继续导入表结构（顺序不能反）：
--     在 auth 库中运行  sql/auth.sql
--     在 exam 库中运行  sql/exam.sql
--  或者直接运行 sql\reset-all.bat 一步到位。
-- ============================================================

DROP DATABASE IF EXISTS `auth`;
DROP DATABASE IF EXISTS `exam`;

CREATE DATABASE `auth`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

CREATE DATABASE `exam`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

-- ----------------------------
-- 校验：应返回 auth、exam 两行，且表数量为 0
-- ----------------------------
SELECT schema_name AS `重建的库`
FROM information_schema.schemata
WHERE schema_name IN ('auth', 'exam')
ORDER BY schema_name;
