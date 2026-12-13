-- ============================================================
--  补齐「管理端学生管理」的演示数据
--
--  背景：sql/auth.sql 里 teacher_student 只有一条（test 老师 -> admin 学生），
--        所以用 admin 登录管理端，「学生管理」页面是空的（不是报错，是没数据）。
--        另外 student 表只有一个叫 admin 的学生，看起来也不像真实数据。
--
--  本脚本做四件事（可重复执行，不会重复插入）：
--    1) 让 admin 老师名下也有学生
--    2) 增加两个演示学生：张三、李四
--    3) 建立「老师-学生」关联
--    4) 建立「年级-班级-学生」和「学生-班级」关联，让学生列表能显示年级班级
--
--  用法：sql\run-sql.bat  sql\fix-admin-demo-data.sql
-- ============================================================

USE `auth`;

-- ---------- 1. admin 老师名下也挂上学生 ----------
INSERT INTO `teacher_student` (`teacher_id`, `student_id`)
SELECT 'ccd4651027364eb19a51601e27074de7', 'ccd4651027364eb19a51601e27074de7'
  FROM DUAL
 WHERE NOT EXISTS (
       SELECT 1 FROM `teacher_student`
        WHERE `teacher_id` = 'ccd4651027364eb19a51601e27074de7'
          AND `student_id` = 'ccd4651027364eb19a51601e27074de7');

-- ---------- 2. 两个演示学生 ----------
INSERT INTO `student` (`id`, `exam_number`, `student_name`, `birthday`, `email`, `gender`, `class_name`)
SELECT 'demo-student-0001', '2024001', '张三', '2006/03/12', 'zhangsan@example.com', '男', '1班'
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `student` WHERE `id` = 'demo-student-0001');

INSERT INTO `student` (`id`, `exam_number`, `student_name`, `birthday`, `email`, `gender`, `class_name`)
SELECT 'demo-student-0002', '2024002', '李四', '2006/07/20', 'lisi@example.com', '女', '2班'
  FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `student` WHERE `id` = 'demo-student-0002');

-- ---------- 3. 老师-学生关联（admin、test 各带两个学生） ----------
INSERT INTO `teacher_student` (`teacher_id`, `student_id`)
SELECT 'ccd4651027364eb19a51601e27074de7', 'demo-student-0001' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `teacher_student`
                    WHERE `teacher_id` = 'ccd4651027364eb19a51601e27074de7'
                      AND `student_id` = 'demo-student-0001');

INSERT INTO `teacher_student` (`teacher_id`, `student_id`)
SELECT 'ccd4651027364eb19a51601e27074de7', 'demo-student-0002' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `teacher_student`
                    WHERE `teacher_id` = 'ccd4651027364eb19a51601e27074de7'
                      AND `student_id` = 'demo-student-0002');

INSERT INTO `teacher_student` (`teacher_id`, `student_id`)
SELECT 'ead10c77ad1242c3bb5f1f2e43aa6712', 'demo-student-0001' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `teacher_student`
                    WHERE `teacher_id` = 'ead10c77ad1242c3bb5f1f2e43aa6712'
                      AND `student_id` = 'demo-student-0001');

-- ---------- 4. 年级-班级-学生 / 学生-班级 ----------
-- 统一挂到已存在的「测试班级1」(grade id = 1f06d016d9964a63bfa1468ade3b8629)
INSERT INTO `grade_classname_student` (`grade_id`, `classname_id`, `student_id`)
SELECT '1f06d016d9964a63bfa1468ade3b8629', '1', 'demo-student-0001' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `grade_classname_student`
                    WHERE `student_id` = 'demo-student-0001');

INSERT INTO `grade_classname_student` (`grade_id`, `classname_id`, `student_id`)
SELECT '1f06d016d9964a63bfa1468ade3b8629', '2', 'demo-student-0002' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `grade_classname_student`
                    WHERE `student_id` = 'demo-student-0002');

INSERT INTO `student_classname` (`student_id`, `classname_id`)
SELECT 'demo-student-0001', '1' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `student_classname` WHERE `student_id` = 'demo-student-0001');

INSERT INTO `student_classname` (`student_id`, `classname_id`)
SELECT 'demo-student-0002', '2' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM `student_classname` WHERE `student_id` = 'demo-student-0002');

-- ---------- 校验 ----------
-- admin 老师名下的学生（应能看到 admin / 张三 / 李四 共 3 条）
SELECT DISTINCT s.`student_name` AS `学生`, s.`exam_number` AS `考号`,
       s.`gender` AS `性别`, g.`grade_name` AS `年级`, c.`class_name` AS `班级`
  FROM `student` s
  LEFT JOIN `grade_classname_student` gs ON s.`id` = gs.`student_id`
  LEFT JOIN `grade` g ON gs.`grade_id` = g.`id`
  LEFT JOIN `classname` c ON gs.`classname_id` = c.`id`
 WHERE s.`id` IN (SELECT `student_id` FROM `teacher_student`
                   WHERE `teacher_id` = 'ccd4651027364eb19a51601e27074de7');

SELECT COUNT(*) AS `teacher_student_行数` FROM `teacher_student`;
SELECT COUNT(*) AS `student_行数` FROM `student`;
