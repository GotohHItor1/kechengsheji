-- ============================================================
--  【已过时】请改用 seed-questions-recent.sql
--
--  本脚本只是把「测试正式考试1」的 10 道 2017 年历史题复制挂到练习/模拟卷上，
--  题目内容和试卷时间仍是 2017 年的。现在已由 seed-questions-recent.sql
--  整体替换演示题库（近年高考风格 + 换了试卷时间），不需要再执行本脚本。
--  保留此文件仅为备查。
-- ============================================================
--
--  修复：练习中心 / 模拟考试 点进去没有题目
--
--  原因：sql/exam.sql 的 paper_question 关联表里，只有两张正式考试的数据
--        测试正式考试1  official  10 题
--        测试正式考试2  official   1 题
--        测试练习1      practice   0 题   <- 练习中心空白
--        测试模拟考试1  simulate   0 题   <- 模拟考试空白
--
--  处理：把「测试正式考试1」的 10 道题挂到这两张空试卷上
--        （同一题库，作答按题目编号判分，互不影响各自的答卷记录）
--
--  本脚本可重复执行，不会重复挂题。
--  用法：sql\run-sql.bat  sql\fix-practice-questions.sql
--        或在任意客户端里对 root 连接直接运行（脚本自带 USE exam）
-- ============================================================

USE `exam`;

-- 1) 测试练习1
INSERT INTO `paper_question` (`paper_id`, `question_id`)
SELECT 'd494206f90394f03902eb5e51e7b9991', s.`question_id`
FROM (SELECT `question_id` FROM `paper_question`
      WHERE `paper_id` = '115bd22d1bf3411697c634507d0a27a7') s
LEFT JOIN (SELECT `question_id` FROM `paper_question`
           WHERE `paper_id` = 'd494206f90394f03902eb5e51e7b9991') t
       ON t.`question_id` = s.`question_id`
WHERE t.`question_id` IS NULL;

-- 2) 测试模拟考试1
INSERT INTO `paper_question` (`paper_id`, `question_id`)
SELECT '6b734c017c2f4f80ad3eac1fdf00b2d8', s.`question_id`
FROM (SELECT `question_id` FROM `paper_question`
      WHERE `paper_id` = '115bd22d1bf3411697c634507d0a27a7') s
LEFT JOIN (SELECT `question_id` FROM `paper_question`
           WHERE `paper_id` = '6b734c017c2f4f80ad3eac1fdf00b2d8') t
       ON t.`question_id` = s.`question_id`
WHERE t.`question_id` IS NULL;

-- 3) 校验：应看到 正式考试1=10、练习1=10、模拟1=10、正式考试2=1
SELECT p.`name` AS `试卷`, p.`type` AS `类型`, COUNT(pq.`question_id`) AS `题目数`
FROM `paper` p
LEFT JOIN `paper_question` pq ON pq.`paper_id` = p.`id`
GROUP BY p.`id`, p.`name`, p.`type`
ORDER BY `题目数` DESC, p.`name`;
