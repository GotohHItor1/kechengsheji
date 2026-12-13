package com.tangyi.web;

import com.tangyi.constant.Role;
import com.tangyi.domain.*;
import com.tangyi.dto.DtoAnswerPaper;
import com.tangyi.dto.DtoResult;
import com.tangyi.dto.DtoRightAndWrong;
import com.tangyi.service.*;
import com.tangyi.utils.IdGen;
import io.swagger.annotations.ApiImplicitParam;
import io.swagger.annotations.ApiImplicitParams;
import io.swagger.annotations.ApiOperation;
import org.apache.commons.beanutils.BeanUtils;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;

/**
 * 考试控制层，负责试卷提交等
 * Created by GotohHItor1 on 2026/12/13.
 */
@RestController
@RequestMapping("/v1/exam")
public class ExamController {

    private static Logger logger = LoggerFactory.getLogger(ExamController.class);

    @Autowired
    ExamService examService;

    @Autowired
    AnswerPaperService answerPaperService;

    @Autowired
    AnswerQuestionService answerQuestionService;

    @Autowired
    AnswerPaperQuestionService answerPaperQuestionService;

    @Autowired
    QuestionService questionService;

    @Autowired
    PaperService paperService;

    @Autowired
    WrongQuestionService wrongQuestionService;

    @Autowired
    PaperAnswerPaperService paperAnswerPaperService;

    @ApiOperation(value = "根据试卷id和题目编号获取题目信息", notes = "根据题目id获取题目详细信息")
    @ApiImplicitParams({
            @ApiImplicitParam(name = "paperId", value = "试卷ID", required = true, dataType = "String", paramType = "path"),
            @ApiImplicitParam(name = "number", value = "题目编号", required = true, dataType = "String", paramType = "path")
    })
    @RequestMapping(value = "/questions/{number}", method = RequestMethod.GET)
    @PreAuthorize("hasAuthority('" + Role.ROLE_TEACHER + "') or hasAuthority('" + Role.ROLE_ADMIN + "') or hasAuthority('" + Role.ROLE_STUDENT + "')")
    public Question getQuestionByPaperIdAndQuestionId(@RequestParam String paperId,
                                                      @RequestParam String username,
                                                      @RequestParam(required = false) String answerPaperId,
                                                      @PathVariable Integer number) {
        Question question = null;
        AnswerQuestion answerQuestion = null;
        if(answerPaperId == null) {
            Paper paper = paperService.getPaperById(paperId);
            if(paper != null) {
                AnswerPaper answerPaper = answerPaperService.findByAnswerUserAndPaperName(username, paper.getName());
                if(answerPaper != null) {
                    answerQuestion = answerQuestionService.getAnswerQuestionByPaperIdAndQuestionNumber(answerPaper.getId(), number);
                }
            }
        }else {
            answerQuestion = answerQuestionService.getAnswerQuestionByPaperIdAndQuestionNumber(answerPaperId, number);
        }

        if(answerQuestion == null) {
            question = questionService.getQuestionByPaperIdAndQuestionNumber(paperId, number);
            if(question != null) {
                //答案和解析都不返回，否则学生打开浏览器调试就能看到正确答案
                question.setAnswer("");
                question.setAnalysis(null);
            }
        } else {
            question = new Question();
            question.setId(answerQuestion.getId());
            question.setNumber(answerQuestion.getNumber());
            question.setTitle(answerQuestion.getTitle());
            question.setScore(answerQuestion.getScore());
            question.setType(answerQuestion.getType());
            question.setOptionA(answerQuestion.getOptionA());
            question.setOptionB(answerQuestion.getOptionB());
            question.setOptionC(answerQuestion.getOptionC());
            question.setOptionD(answerQuestion.getOptionD());
            question.setAnswer(answerQuestion.getAnswer());
            //解析同样不下发
            question.setAnalysis(null);
        }
        return question;
    }

    @RequestMapping(value = "/submit/{type}/{username}", method = RequestMethod.POST)
    @PreAuthorize("hasAuthority('" + Role.ROLE_TEACHER + "') or hasAuthority('" + Role.ROLE_ADMIN + "') or hasAuthority('" + Role.ROLE_STUDENT + "')")
    public ResponseEntity<?> submit(@RequestBody Paper paper, @PathVariable String type,
                                    @PathVariable String username,
                                    @RequestParam(required = false) String answerPaperId) {
        /**
         * 更改试卷状态，finished:true
         */
        if(type.equals("official")) {
            /**
             * 正式考试
             */
            AnswerPaper answerPaper = new AnswerPaper();
            if(answerPaperId != null) {
                answerPaper.setId(answerPaperId);
            }else {
                return new ResponseEntity<Object>(HttpStatus.INTERNAL_SERVER_ERROR);
            }
            answerPaper.setAnswerTime(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
            answerPaper.setPaperName(paper.getName());
            answerPaper.setAnswerUser(username);
            answerPaper.setChecked("false");
            answerPaper.setFinished("true");
            answerPaper.setType("official");
            examService.updateAnswerPaper(answerPaper);
            // 交卷即自动批改客观题，并把错题收进错题本
            gradeObjective(paper, answerPaperId, username);
        } else if(type.equals("simulate")) {
            /**
             * 模拟考试
             */
            AnswerPaper answerPaper = new AnswerPaper();
            if(answerPaperId != null) {
                answerPaper.setId(answerPaperId);
            }else {
                return new ResponseEntity<Object>(HttpStatus.INTERNAL_SERVER_ERROR);
            }
            answerPaper.setAnswerTime(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
            answerPaper.setPaperName(paper.getName());
            answerPaper.setAnswerUser(username);
            answerPaper.setChecked("false");
            answerPaper.setFinished("true");
            answerPaper.setType("simulate");
            examService.updateAnswerPaper(answerPaper);
            // 交卷即自动批改客观题，并把错题收进错题本
            gradeObjective(paper, answerPaperId, username);
        }else if(type.equals("practice")) {
            /**
             * 1.接收提交的试卷
             * 2.计算成绩
             * 3.记录考试记录
             * 4.返回计算结果
             */
            int score = 0;

            //正确题目数
            double right = 0.0;

            //错误题目数
            double wrong = 0.0;

            double correctRate = 0.0;

            List<Question> questions = questionService.getQuestionByPaperId(paper.getId());

            AnswerPaper answerPaper = answerPaperService.findByAnswerUserAndPaperName(username, paper.getName());

            /* 没有答卷（学生一道题都没保存就交卷）时不能直接空指针 */
            List<AnswerQuestion> answerQuestions = answerPaper == null
                    ? new ArrayList<AnswerQuestion>()
                    : answerQuestionService.findByAnswerPaperId(answerPaper.getId());

            /*保存题目信息，返回给前端*/
            List<DtoRightAndWrong> results = new ArrayList<DtoRightAndWrong>();

            DtoRightAndWrong dtoRightAndWrong = null;

            //遍历提交的试卷的题目
            for(AnswerQuestion answerQuestion : answerQuestions) {

                //遍历包含正确答案的题目
                for(Question question : questions) {
                    /**
                     * 1.题目序号相同
                     * 2.结果与答案相同
                     */
                    if(answerQuestion.getNumber() != null
                            && answerQuestion.getNumber().equals(question.getNumber())) {
                        /* 学生未作答时 answer 为 null，不能直接 equals 否则 500 */
                    if(answerQuestion.getAnswer() != null && answerQuestion.getAnswer().equals(question.getAnswer())) {
                        /*累计得分*/
                        score += Integer.parseInt(question.getScore());
                        right ++;
                        /* 这次做对了，从错题本移除 */
                        removeWrongQuestion(username, question.getId());
                    }else {
                        wrong ++;
                        //记录错题
                        dtoRightAndWrong = new DtoRightAndWrong();
                        dtoRightAndWrong.setQuestion(question);
                        dtoRightAndWrong.setAnswerQuestion(answerQuestion);
                        results.add(dtoRightAndWrong);

                        //保存错题（与正式考试共用一套归集逻辑，同一题只保留一条）
                        saveWrongQuestion(answerQuestion, question, username, paper.getName());
                    }
                    }
                }
            }
            //计算正确率
            /* 一道题都没作答时避免 0/0 得到 NaN（NaN 会让返回的 JSON 非法） */
            correctRate = (right + wrong) > 0 ? (right / (right + wrong)) * 100 : 0.0;

            DtoResult result = new DtoResult();
            result.setScore(score);
            result.setRight(right);
            result.setWrong(wrong);
            result.setCorrectRate(correctRate);
            result.setResults(results);

            /* 练习交卷也要把成绩与完成状态写回答卷：
               否则“我的记录”里练习得分永远是 0，“成绩分析”也统计不到练习。 */
            if(answerPaper != null) {
                AnswerPaper graded = new AnswerPaper();
                graded.setId(answerPaper.getId());
                graded.setScore(String.valueOf(score));
                graded.setChecked("true");
                graded.setFinished("true");
                graded.setType("practice");
                graded.setAnswerTime(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
                answerPaperService.updatePaper(graded);
            }

            Paper paper1 = paperService.getPaperById(paper.getId());
            //更新参与人数
            if(paper1 != null) {
                paper1.setPeoples(String.valueOf(parsePeoples(paper1.getPeoples()) + 1));
                paperService.updatePaper(paper1);
            }

            return new ResponseEntity<Object>(result, HttpStatus.OK);
        }
        Paper paper1 = paperService.getPaperById(paper.getId());
        //更新参与人数（原写法 getPeoples() + 1 是字符串拼接，"1"+1 会变成 "11"）
        if(paper1 != null) {
            paper1.setPeoples(String.valueOf(parsePeoples(paper1.getPeoples()) + 1));
            paperService.updatePaper(paper1);
        }
        return new ResponseEntity<Object>(HttpStatus.OK);
    }

    /* ==================== 自动判分 / 错题归集 ==================== */

    /**
     * 自动批改客观题（选择题）：
     * 1. 把每道选择题的对错换算成 mark_score 写回 answer_question；
     * 2. 汇总客观题得分写回 answer_paper.score；
     * 3. 答错的题写入 wrong_question，答对则从错题本移除。
     * 主观题（简答题）不打分，等老师批改，因此存在简答题时 checked 仍为 false。
     */
    private void gradeObjective(Paper paper, String answerPaperId, String username) {
        try {
            String paperId = paper != null ? paper.getId() : null;
            if(paperId == null) {
                PaperAnswerPaper mapping = paperAnswerPaperService.getByAnswerPaperId(answerPaperId);
                if(mapping != null) {
                    paperId = mapping.getPaperId();
                }
            }
            if(paperId == null) {
                logger.warn("自动判分跳过：找不到试卷id, answerPaperId={}", answerPaperId);
                return;
            }

            List<Question> questions = questionService.getQuestionByPaperId(paperId);
            List<AnswerQuestion> answers = answerQuestionService.findByAnswerPaperId(answerPaperId);
            if(questions == null || answers == null || answers.isEmpty()) {
                return;
            }

            int objectiveScore = 0;
            int shortAnswerTotal = 0;
            for(Question question : questions) {
                if(question.getType() != null && !"选择题".equals(question.getType())) {
                    shortAnswerTotal++;
                }
            }

            String paperName = paper != null ? paper.getName() : null;

            for(AnswerQuestion answer : answers) {
                Question matched = null;
                for(Question question : questions) {
                    if(question.getNumber() != null && answer.getNumber() != null
                            && question.getNumber().equals(answer.getNumber())) {
                        matched = question;
                        break;
                    }
                }
                if(matched == null || !"选择题".equals(matched.getType())) {
                    continue;
                }

                boolean right = answer.getAnswer() != null
                        && matched.getAnswer() != null
                        && answer.getAnswer().equals(matched.getAnswer());

                int got = 0;
                if(right) {
                    try {
                        got = Integer.parseInt(matched.getScore());
                    } catch (Exception e) {
                        got = 0;
                    }
                }
                objectiveScore += got;

                // 写出每题得分，老师批改主观题后调用 calculate 会直接累加
                AnswerQuestion patch = new AnswerQuestion();
                patch.setId(answer.getId());
                patch.setMarkScore(String.valueOf(got));
                answerQuestionService.updateAnswerQuestion(patch);

                if(right) {
                    removeWrongQuestion(username, matched.getId());
                } else {
                    saveWrongQuestion(answer, matched, username, paperName);
                }
            }

            AnswerPaper graded = new AnswerPaper();
            graded.setId(answerPaperId);
            graded.setScore(String.valueOf(objectiveScore));
            // 全卷都是选择题 → 直接算已批改；否则等老师批改主观题
            graded.setChecked(shortAnswerTotal > 0 ? "false" : "true");
            answerPaperService.updatePaper(graded);
        } catch (Exception e) {
            logger.error("自动判分失败", e);
        }
    }

    /** 把一道答错的题写入错题本（同一学生同一道题只保留一条） */
    private void saveWrongQuestion(AnswerQuestion answer, Question question, String username, String paperName) {
        try {
            String id = "WQ_" + username + "_" + question.getId();
            // 先删再插：同一学生同一道题只保留一条，重做时更新为最新作答
            try {
                wrongQuestionService.deleteQuestion(id);
            } catch (Exception ignore) {
                // 本来就没有这条记录
            }
            WrongQuestion wrong = new WrongQuestion();
            wrong.setId(id);
            wrong.setUsername(username);
            wrong.setPaperName(cut(paperName, 255));
            wrong.setNumber(answer.getNumber() == null ? null : String.valueOf(answer.getNumber()));
            wrong.setType(question.getType());
            wrong.setTitle(cut(question.getTitle(), 255));
            wrong.setSimpleTitle(cut(question.getSimpleTitle(), 255));
            wrong.setOptionA(cut(question.getOptionA(), 255));
            wrong.setOptionB(cut(question.getOptionB(), 255));
            wrong.setOptionC(cut(question.getOptionC(), 255));
            wrong.setOptionD(cut(question.getOptionD(), 255));
            wrong.setContent(cut(question.getContent(), 255));
            wrong.setScore(question.getScore());
            wrong.setAnswer(cut(answer.getAnswer(), 255));
            wrong.setRightAnswer(cut(question.getAnswer(), 255));
            wrong.setAnalysis(cut(question.getAnalysis(), 255));
            wrongQuestionService.saveQuestion(wrong);
        } catch (Exception e) {
            logger.error("写入错题本失败", e);
        }
    }

    /** 这次做对了就把之前收录的错题移除 */
    private void removeWrongQuestion(String username, String questionId) {
        try {
            String id = "WQ_" + username + "_" + questionId;
            wrongQuestionService.deleteQuestion(id);
        } catch (Exception e) {
            logger.warn("移除错题失败: {}", e.getMessage());
        }
    }

    /** 错题表里长文本列是 varchar(255)，超长会写入失败，先截断 */
    private static String cut(String value, int max) {
        if(value == null) {
            return null;
        }
        return value.length() <= max ? value : value.substring(0, max);
    }

    private static int parsePeoples(String peoples) {
        try {
            return Integer.parseInt(peoples);
        } catch (Exception e) {
            return 0;
        }
    }

    /**
     * 提交题目
     * @param username
     * @param dtoAnswerPaper
     * @return
     */
    @RequestMapping(value = "/submit/one/{username}", method = RequestMethod.POST)
    @PreAuthorize("hasAuthority('" + Role.ROLE_TEACHER + "') or hasAuthority('" + Role.ROLE_ADMIN + "') or hasAuthority('" + Role.ROLE_STUDENT + "')")
    public ResponseEntity<?> submitOne(@PathVariable String username, @RequestBody DtoAnswerPaper dtoAnswerPaper) {
        Paper paper = dtoAnswerPaper.getPaper();
        Question question = dtoAnswerPaper.getQuestion();
        //判断数据库是否保存了这次答卷
        AnswerPaper answerPaper = answerPaperService.getAnswerPaperByNameAndUser(paper.getName(), username);
        AnswerQuestion answerQuestion = null;
        AnswerPaperQuestion answerPaperQuestion = null;
        List<AnswerQuestion> answerQuestions = null;
        //重新生成id
        String answerPaperId = IdGen.uuid();
        String answerQuestionId = IdGen.uuid();
        //答卷为空，则执行保存
        if(answerPaper == null) {
            answerPaper = new AnswerPaper();
            answerPaper.setId(answerPaperId);
            answerPaper.setAnswerTime(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss").format(new Date()));
            answerPaper.setPaperName(paper.getName());
            answerPaper.setType(paper.getType());
            answerPaper.setAnswerUser(username);
            answerPaper.setChecked("false");
            answerPaper.setFinished("false");

            //保存答卷
            answerPaperService.saveAnswerPaper(answerPaper);

            // TODO: 2017-04-17 保存试卷答卷
            PaperAnswerPaper paperAnswerPaper = new PaperAnswerPaper();
            paperAnswerPaper.setPaperId(paper.getId());
            paperAnswerPaper.setAnswerPaperId(answerPaperId);
            paperAnswerPaperService.save(paperAnswerPaper);

            //新记录
            answerQuestion = new AnswerQuestion();
            //初始化信息
            answerQuestion.setId(answerQuestionId);
            answerQuestion.setTitle(question.getTitle());
            answerQuestion.setType(question.getType());
            answerQuestion.setNumber(question.getNumber());
            answerQuestion.setOptionA(question.getOptionA());
            answerQuestion.setOptionB(question.getOptionB());
            answerQuestion.setOptionC(question.getOptionC());
            answerQuestion.setOptionD(question.getOptionD());
            answerQuestion.setContent(question.getContent());
            answerQuestion.setScore(question.getScore());
            answerQuestion.setAnalysis(question.getAnalysis());
            answerQuestion.setAnswer(question.getAnswer());


            answerPaperQuestion = new AnswerPaperQuestion();
            answerPaperQuestion.setAnswerPaperId(answerPaper.getId());
            answerPaperQuestion.setAnswerQuestionId(answerQuestionId);

            //保存
            answerQuestionService.saveAnswerQuestion(answerQuestion);
            answerPaperQuestionService.saveAnswerPaperQuestion(answerPaperQuestion);

            return new ResponseEntity<Object>(answerPaper, HttpStatus.OK);
        } else {
            answerQuestions = answerQuestionService.findByAnswerPaperId(answerPaper.getId());
            if(answerQuestions != null && answerQuestions.size() > 0) {
                int count = 0;
                AnswerQuestion existAnswerQuestion = null;
                for(AnswerQuestion question1 : answerQuestions) {
                    if (question1.getNumber().equals(question.getNumber())) {
                        count++;
                        existAnswerQuestion = question1;//保存当前存在的记录
                    }
                }
                //记录不存在
                if(count == 0) {
                    //新记录
                    answerQuestion = new AnswerQuestion();
                    answerPaperQuestion = new AnswerPaperQuestion();


                    answerQuestion = new AnswerQuestion();
                    //初始化信息
                    answerQuestion.setId(answerQuestionId);
                    answerQuestion.setTitle(question.getTitle());
                    answerQuestion.setType(question.getType());
                    answerQuestion.setNumber(question.getNumber());
                    answerQuestion.setOptionA(question.getOptionA());
                    answerQuestion.setOptionB(question.getOptionB());
                    answerQuestion.setOptionC(question.getOptionC());
                    answerQuestion.setOptionD(question.getOptionD());
                    answerQuestion.setContent(question.getContent());
                    answerQuestion.setScore(question.getScore());
                    answerQuestion.setAnalysis(question.getAnalysis());
                    answerQuestion.setAnswer(question.getAnswer());


                    answerPaperQuestion = new AnswerPaperQuestion();
                    answerPaperQuestion.setAnswerPaperId(answerPaper.getId());
                    answerPaperQuestion.setAnswerQuestionId(answerQuestionId);

                    //保存
                    answerQuestionService.saveAnswerQuestion(answerQuestion);
                    answerPaperQuestionService.saveAnswerPaperQuestion(answerPaperQuestion);
                } else {
                    //记录存在，则执行更新
                    // TODO: 2017/3/30
                    //更新当前存在的记录
                    existAnswerQuestion.setAnswer(question.getAnswer());

                    answerQuestionService.updateAnswerQuestion(existAnswerQuestion);
                }
            }
        }
        return new ResponseEntity<Object>(answerPaper, HttpStatus.OK);
    }
}
