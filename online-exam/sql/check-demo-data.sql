-- ============================================================
--  自检：每张试卷到底有多少题、有没有“缺题号”的题
--  题号缺失会导致学生端考试页取不到题（表现为题目空白）
--
--  用法：sql\run-sql.bat  sql\check-demo-data.sql
-- ============================================================

USE `exam`;

-- 1) 每张试卷的题目数 / 题号异常的题目数 / 总分
SELECT p.`id`                                                   AS `paper_id`,
       p.`type`                                                 AS `paper_type`,
       COUNT(pq.`question_id`)                                  AS `q_count`,
       SUM(CASE WHEN q.`number` IS NULL OR q.`number` <= 0
                THEN 1 ELSE 0 END)                              AS `bad_number`,
       IFNULL(SUM(q.`score`), 0)                                AS `total_score`
  FROM `paper` p
  LEFT JOIN `paper_question` pq ON pq.`paper_id` = p.`id`
  LEFT JOIN `question` q        ON q.`id` = pq.`question_id`
 GROUP BY p.`id`, p.`type`, p.`start_time`
 ORDER BY p.`start_time`;

-- 2) 题库里题号为空或重复的题目
SELECT `paper_name`, `number`, COUNT(1) AS `cnt`
  FROM `question`
 WHERE `number` IS NULL OR `number` <= 0
 GROUP BY `paper_name`, `number`;

-- 3) 同一张试卷内题号重复的情况（正常应为 0 行）
SELECT q.`paper_name`, q.`number`, COUNT(1) AS `dup`
  FROM `question` q
 WHERE q.`number` IS NOT NULL
 GROUP BY q.`paper_name`, q.`number`
HAVING COUNT(1) > 1;

-- 4) 题目总数
SELECT COUNT(*) AS `total_questions` FROM `question`;
