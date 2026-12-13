'use strict';

angular.module('exam')
    .component('exam', {
        templateUrl: 'components/exam/exam.template.html',
        controller: function ExamController($scope, $http, $state, $injector, $stateParams, localStorageService, $modal, $timeout, $q, ErrorService) {

            /* 试卷（来自列表页的 state 参数，刷新后会丢失） */
            $scope.paper = $stateParams.paper;
            if (!$scope.paper || !$scope.paper.id) {
                $state.go('recently');
                return;
            }

            /* 试卷id（保留原名，模板/旧代码都在用） */
            $scope.papaerId = $scope.paper.id;

            /* 考试时长（分钟）= 结束时间 - 开始时间。
               原写法先 % 86400000 再 % 3600000，会把整小时全部抹掉，
               4 小时的试卷会算成 0 分钟，所以改成直接相减。 */
            var paperStart = new Date($scope.paper.startTime).getTime();
            var paperEnd = new Date($scope.paper.endTime).getTime();
            var durationMinutes = (isFinite(paperStart) && isFinite(paperEnd) && paperEnd > paperStart)
                ? Math.round((paperEnd - paperStart) / 60000)
                : 120;
            $scope.totalTime = durationMinutes;

            /* 分数统计 */
            $scope.totalScore = 0;
            $scope.selectTotalScore = 0;
            $scope.simpleTotalScore = 0;

            /* 倒计时截止时间：从进入考试那一刻起，按试卷的完整时长倒数。
               不能直接取试卷的 end_time —— 一旦试卷时间早于当前时间，
               angular-timer 会认为已超时，立刻触发自动交卷。 */
            $scope.endTime = Date.now() + durationMinutes * 60000;

            /* 题目分类 */
            $scope.select = [];
            $scope.simple = [];

            /* 本题库中该试卷实际存在的题目编号（升序，允许不连续） */
            $scope.numbers = [];
            /* 题目总数 = 实际存在的题目数 */
            $scope.count = 0;
            /* 当前题目在 numbers 中的下标 与 展示用的第几题 */
            $scope.currentIndex = 0;
            $scope.currentPosition = 1;

            /* 考试结束标志 */
            $scope.end = false;
            /* 考试时间结束 */
            $scope.timeUp = false;

            /* 当前题目 */
            $scope.currentQuestion = {};
            $scope.currentQuestionNumber = 0;

            /* 答卷（第一次保存题目后由后端返回） */
            $scope.answerPapers = null;

            /* 防重复提交 */
            $scope.submitting = false;

            /* ---------------- 弹窗 ---------------- */
            var startModal = $modal({
                scope: $scope,
                templateUrl: 'components/exam/startModal.template.html',
                show: false
            });

            var endModal = $modal({
                scope: $scope,
                templateUrl: 'components/exam/endModal.template.html',
                show: false
            });

            var successModal = $modal({
                scope: $scope,
                templateUrl: 'components/exam/successModal.template.html',
                show: false
            });

            var failModal = $modal({
                scope: $scope,
                templateUrl: 'components/exam/failModal.template.html',
                show: false
            });

            /* ---------------- 工具 ---------------- */
            var currentUsername = function () {
                var user = localStorageService.get('user');
                return user ? user.username : '';
            };

            /**
             * 取出题目编号并升序排序。
             * 不能假设编号是 1..N 连续的：种子数据里就存在 1..8,10,11（缺 9）这种情况。
             */
            var sortedNumbers = function (list) {
                var arr = [];
                for (var i = 0; i < list.length; i++) {
                    var n = list[i] ? Number(list[i].number) : NaN;
                    if (!isNaN(n) && arr.indexOf(n) === -1) {
                        arr.push(n);
                    }
                }
                arr.sort(function (a, b) { return a - b; });
                return arr;
            };

            /* ---------------- 获取试卷（题目列表 + 总分） ---------------- */
            var getPaper = function (paperId) {
                $scope.isLoading = true;

                $http.get('/exam/v1/questions/papers/' + paperId + '/ignore').then(function (success) {
                    var list = success.data || [];
                    var select = [];
                    var simple = [];

                    $scope.totalScore = 0;
                    $scope.selectTotalScore = 0;
                    $scope.simpleTotalScore = 0;

                    for (var i = 0; i < list.length; i++) {
                        var item = list[i];
                        var score = Number(item.score) || 0;
                        if (item.type === '选择题') {
                            select.push(item);
                            $scope.selectTotalScore += score;
                        } else if (item.type === '简答题') {
                            simple.push(item);
                            $scope.simpleTotalScore += score;
                        }
                        $scope.totalScore += score;
                    }

                    $scope.select = select;
                    $scope.simple = simple;
                    $scope.numbers = sortedNumbers(list);
                    $scope.count = $scope.numbers.length;

                    if ($scope.count === 0) {
                        endModal.$promise.then(endModal.show);
                        return;
                    }

                    $scope.end = false;
                    getQuestion(0);
                    startModal.$promise.then(startModal.show);
                }, function (error) {
                    ErrorService.error(error);
                });
            };

            /* ---------------- 获取指定下标的题目 ---------------- */
            var getQuestion = function (index) {
                if (index < 0 || index >= $scope.numbers.length) {
                    return;
                }

                var number = $scope.numbers[index];
                $scope.currentIndex = index;
                $scope.currentPosition = index + 1;
                $scope.isLoading = true;

                var url = '/exam/v1/exam/questions/' + number
                    + '?paperId=' + $scope.papaerId
                    + '&username=' + currentUsername();

                if ($scope.answerPapers && $scope.answerPapers.id) {
                    url += '&answerPaperId=' + $scope.answerPapers.id;
                }

                $http.get(url).then(function (success) {
                    var question = success.data;

                    /* 该编号在题库中缺失时，自动跳到下一个存在的题目，避免整页卡死 */
                    if (!question) {
                        if (index + 1 < $scope.numbers.length) {
                            getQuestion(index + 1);
                        } else {
                            $scope.end = true;
                            endModal.$promise.then(endModal.show);
                        }
                        return;
                    }

                    $scope.currentQuestion = question;
                    $scope.currentQuestionNumber = question.number;
                }, function (error) {
                    ErrorService.error(error);
                });
            };

            /* ---------------- 保存当前题目（第一次调用会创建答卷） ---------------- */
            var submitCurrent = function () {
                var deferred = $q.defer();
                var question = $scope.currentQuestion;

                if (!question || question.number === undefined || question.number === null) {
                    deferred.resolve(null);
                    return deferred.promise;
                }

                $http.post('/exam/v1/exam/submit/one/' + currentUsername(), {
                    paper: $scope.paper,
                    question: question
                }).then(function (success) {
                    /* 第一次提交时后端返回答卷信息 */
                    if (success.data) {
                        $scope.answerPapers = success.data;
                    }
                    deferred.resolve($scope.answerPapers);
                }, function (error) {
                    deferred.reject(error);
                });

                return deferred.promise;
            };

            /* ---------------- 交卷 ---------------- */
            var postSubmit = function (answerPaperId) {
                var onSuccess = function () {
                    successModal.$promise.then(successModal.show);
                    /* 交卷后客观题已自动判分，直接取回答卷展示成绩；失败则回考试列表 */
                    $http.get('/exam/v1/answer-papers/' + answerPaperId).then(function (response) {
                        $timeout(function () {
                            successModal.$promise.then(successModal.hide);
                            $injector.get('$state').go('results', { paper: response.data });
                        }, 800);
                    }, function () {
                        $timeout(function () {
                            successModal.$promise.then(successModal.hide);
                            $injector.get('$state').go('recently');
                        }, 1200);
                    });
                };
                var onFail = function () {
                    $scope.submitting = false;
                    failModal.$promise.then(failModal.show);
                    $timeout(function () {
                        failModal.$promise.then(failModal.hide);
                    }, 1500);
                };

                $http.post('/exam/v1/exam/submit/official/' + currentUsername()
                    + '?answerPaperId=' + answerPaperId, $scope.paper)
                    .then(onSuccess, onFail);
            };

            $scope.submit = function () {
                if ($scope.submitting) {
                    return;
                }
                $scope.submitting = true;

                /* 先把当前题目的答案保存一次：
                   否则“答完最后一题直接点交卷”会丢这一题的作答，判分也会漏题。
                   保存成功后后端会返回（或已有）答卷信息。 */
                submitCurrent().then(function () {
                    if ($scope.answerPapers && $scope.answerPapers.id) {
                        postSubmit($scope.answerPapers.id);
                    } else {
                        $scope.submitting = false;
                        failModal.$promise.then(failModal.show);
                        $timeout(function () {
                            failModal.$promise.then(failModal.hide);
                        }, 1500);
                    }
                }, function () {
                    $scope.submitting = false;
                    failModal.$promise.then(failModal.show);
                    $timeout(function () {
                        failModal.$promise.then(failModal.hide);
                    }, 1500);
                });
            };

            /* ---------------- 上一题 / 下一题 ---------------- */
            $scope.before = function () {
                if ($scope.currentIndex <= 0) {
                    return;
                }
                /* 切换前先保存当前答案 */
                submitCurrent();
                getQuestion($scope.currentIndex - 1);
            };

            $scope.next = function () {
                /* 切换前先保存当前答案 */
                submitCurrent();

                if ($scope.currentIndex >= $scope.numbers.length - 1) {
                    $scope.end = true;
                    return;
                }

                getQuestion($scope.currentIndex + 1);
            };

            /* ---------------- 时间到自动交卷 ---------------- */
            $scope.callbackTimer = {};
            $scope.callbackTimer.finished = function () {
                $scope.timeUp = true;
                $scope.submit();
            };

            /* 初始化 */
            getPaper($scope.papaerId);
        }
    });
