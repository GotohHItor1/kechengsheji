-- ============================================================
--  init-all.sql 的第 1 段：创建 auth 库并切换过去
--  本文件仅用于拼接，请勿单独执行
-- ============================================================

CREATE DATABASE IF NOT EXISTS `auth`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

USE `auth`;
