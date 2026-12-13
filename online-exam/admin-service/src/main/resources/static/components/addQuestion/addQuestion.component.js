'use strict';

angular.
module('addQuestion').
component('addQuestion', {
    templateUrl: 'components/addQuestion/addQuestion.template.html',
    controller: function AddQuestionController($scope, $http, $stateParams, $timeout, $injector, $state) {

        /*试卷*/
        $scope.paper = $stateParams.paper;

        /*当前页签：single 单题录入 / batch 批量导入 / library 从题库复制*/
        $scope.tab = 'single';

        /*题目*/
        $scope.question = {};

        /*题目类型*/
        $scope.type = '选择题';

        /*==============================================================*/
        /*                          单题录入                             */
        /*==============================================================*/

        $scope.submit = function() {
        	if($scope.type == '选择题') {
                $scope.question.select.type = '选择题';
        	    //保存选择题
        		$http.post('/exam/v1/questions/' + $scope.paper.id, $scope.question.select).then(function (response) {
                    //保存成功
                    $(".save-success").removeClass("in").show();
                    $(".save-success").delay(200).addClass("in").fadeOut(2000);
                }, function (error) {
                    //保存失败
                    //把后端的校验原因告诉老师（例如题干为空、没选题号重复）
                    if(error && typeof error.data === 'string' && error.data) {
                        alert('保存失败：' + error.data);
                    }
                    $(".save-fail").removeClass("in").show();
                    $(".save-fail").delay(200).addClass("in").fadeOut(2000);
                });
        	}else if($scope.type == '简答题') {
                $scope.question.simple.type = '简答题';
        	    //保存简答题
                $http.post('/exam/v1/questions/' + $scope.paper.id, $scope.question.simple).then(function (response) {
                    //保存成功
                    $(".save-success").removeClass("in").show();
                    $(".save-success").delay(200).addClass("in").fadeOut(2000);
                }, function (error) {
                    //保存失败
                    if(error && typeof error.data === 'string' && error.data) {
                        alert('保存失败：' + error.data);
                    }
                    $(".save-fail").removeClass("in").show();
                    $(".save-fail").delay(200).addClass("in").fadeOut(2000);
                });
        	}
        };

        /*==============================================================*/
        /*                          批量导入                             */
        /*==============================================================*/

        $scope.batchType = '选择题';
        $scope.batchText = '';
        $scope.batchRows = [];
        $scope.batchParsed = false;
        $scope.importing = false;
        $scope.batchResult = null;

        var trim = function (value) {
            return (value === null || value === undefined) ? '' : String(value).replace(/^\s+|\s+$/g, '');
        };

        /*解析一行：优先 Tab（从 Excel 复制），其次 | 或全角 ｜ */
        var splitCells = function (line) {
            if (line.indexOf('\t') >= 0) {
                return line.split('\t');
            }
            if (line.indexOf('|') >= 0 || line.indexOf('｜') >= 0) {
                return line.split(/[|｜]/);
            }
            return null;
        };

        /*答案统一成数据库使用的 optionA ~ optionD */
        var normalizeChoiceAnswer = function (value) {
            var s = trim(value).replace(/\s/g, '').replace(/[.。、,，]$/, '').toUpperCase();
            if (/^[A-D]$/.test(s)) {
                return 'option' + s;
            }
            if (/^OPTION[A-D]$/.test(s)) {
                return 'option' + s.charAt(6);
            }
            return null;
        };

        /*分值必须是大于 0 的整数*/
        var normalizeScore = function (value) {
            var s = trim(value);
            if (!/^\d+$/.test(s)) {
                return null;
            }
            var number = parseInt(s, 10);
            return number > 0 ? number : null;
        };

        /*填入示例，方便老师照着改*/
        $scope.fillSample = function () {
            if ($scope.batchType === '简答题') {
                $scope.batchText = [
                    '简述洋务运动失败的原因。| 只引进技术不改变制度；顽固派阻挠；依赖外国；甲午战败标志其破产。| 10 | 从制度层面分析',
                    '评价辛亥革命的历史意义。| 推翻君主专制、建立共和政体、民主共和观念深入人心；但没有改变半殖民地半封建社会的性质。| 10'
                ].join('\n');
            } else {
                $scope.batchText = [
                    '秦朝负责监察百官的中央官职是（ ）| 丞相 | 太尉 | 御史大夫 | 郡守 | C | 2 | 御史大夫掌监察',
                    '下列事件按时间先后排列正确的是（ ）| 商鞅变法→秦统一→焚书坑儒 | 秦统一→商鞅变法→焚书坑儒 | 焚书坑儒→商鞅变法→秦统一 | 商鞅变法→焚书坑儒→秦统一 | A | 2'
                ].join('\n');
            }
        };

        /*解析粘贴内容，生成预览（不提交）*/
        $scope.parseBatch = function () {
            var text = $scope.batchText || '';
            var lines = text.split(/\r?\n/);
            var type = $scope.batchType === '简答题' ? '简答题' : '选择题';
            var rows = [];

            for (var i = 0; i < lines.length; i++) {
                var line = trim(lines[i]);
                /*空行和以 # 开头的说明行直接跳过*/
                if (!line || line.charAt(0) === '#') {
                    continue;
                }
                var row = { lineNo: i + 1, raw: line, ok: true, reason: '', question: null, answerText: '', titleText: '' };
                var cells = splitCells(line);
                if (!cells) {
                    row.ok = false;
                    row.reason = '没有找到分隔符（请用 Tab 或 | 分隔）';
                    rows.push(row);
                    continue;
                }
                var cols = [];
                for (var c = 0; c < cells.length; c++) {
                    cols.push(trim(cells[c]));
                }

                if (type === '选择题') {
                    if (cols.length < 7) {
                        row.ok = false;
                        row.reason = '列数不足：需要 题干|A|B|C|D|答案|分值（解析可选）';
                    } else if (!cols[0]) {
                        row.ok = false;
                        row.reason = '题干为空';
                    } else if (!cols[1] || !cols[2] || !cols[3] || !cols[4]) {
                        row.ok = false;
                        row.reason = 'A/B/C/D 四个选项都要填';
                    } else {
                        var answer = normalizeChoiceAnswer(cols[5]);
                        var score = normalizeScore(cols[6]);
                        if (!answer) {
                            row.ok = false;
                            row.reason = '答案只能填 A / B / C / D';
                        } else if (!score) {
                            row.ok = false;
                            row.reason = '分值必须是大于 0 的整数';
                        } else {
                            row.question = {
                                title: cols[0], type: '选择题',
                                optionA: cols[1], optionB: cols[2], optionC: cols[3], optionD: cols[4],
                                answer: answer, score: String(score), analysis: cols[7] || ''
                            };
                        }
                    }
                } else {
                    if (cols.length < 3) {
                        row.ok = false;
                        row.reason = '列数不足：需要 题干|答案|分值（解析可选）';
                    } else if (!cols[0]) {
                        row.ok = false;
                        row.reason = '题干为空';
                    } else if (!cols[1]) {
                        row.ok = false;
                        row.reason = '参考答案为空';
                    } else {
                        var simpleScore = normalizeScore(cols[2]);
                        if (!simpleScore) {
                            row.ok = false;
                            row.reason = '分值必须是大于 0 的整数';
                        } else {
                            row.question = {
                                title: cols[0], type: '简答题', answer: cols[1],
                                score: String(simpleScore), analysis: cols[3] || ''
                            };
                        }
                    }
                }

                if (row.question) {
                    row.titleText = row.question.title;
                    row.answerText = row.question.type === '选择题'
                        ? row.question.answer.charAt(6)
                        : row.question.answer;
                } else {
                    row.titleText = row.raw;
                }
                rows.push(row);
            }

            $scope.batchRows = rows;
            $scope.batchParsed = true;
            $scope.batchResult = null;
            if (!rows.length) {
                alert('没有解析到任何题目，请检查粘贴内容');
            }
        };

        /*真正提交批量导入*/
        $scope.importBatch = function () {
            if (!$scope.paper || !$scope.paper.id) {
                alert('没有拿到试卷信息，请从「考试管理」重新进入添加试题页面');
                return;
            }
            if (!$scope.batchParsed || !$scope.batchRows.length) {
                alert('请先点击「解析预览」');
                return;
            }
            var payload = [];
            for (var i = 0; i < $scope.batchRows.length; i++) {
                if ($scope.batchRows[i].ok && $scope.batchRows[i].question) {
                    payload.push($scope.batchRows[i].question);
                }
            }
            if (!payload.length) {
                alert('预览里没有格式正确的题目，请先修正红色行');
                return;
            }
            $scope.importing = true;
            $http.post('/exam/v1/questions/' + $scope.paper.id + '/batch', payload).then(function (response) {
                $scope.importing = false;
                $scope.batchResult = response.data;
                /*导入成功后清掉预览，避免重复导入*/
                $scope.batchRows = [];
                $scope.batchParsed = false;
                $scope.batchText = '';
            }, function (error) {
                $scope.importing = false;
                alert('导入失败：' + ((error && typeof error.data === 'string' && error.data) ? error.data : '请稍后重试'));
            });
        };

        /*==============================================================*/
        /*                        从题库复制                             */
        /*==============================================================*/

        $scope.library = [];
        $scope.libraryLoading = false;
        $scope.libraryFilter = '';
        $scope.selectedIds = {};
        $scope.allSelected = false;
        $scope.libraryResult = null;
        $scope.copying = false;

        $scope.loadLibrary = function () {
            if (!$scope.paper || !$scope.paper.id) {
                return;
            }
            $scope.libraryLoading = true;
            $scope.libraryResult = null;
            $http.get('/exam/v1/questions', { params: { pageIndex: 1, pageSize: 200 } }).then(function (response) {
                var data = response.data || {};
                $scope.library = data.list || [];
                $scope.libraryLoading = false;
            }, function () {
                $scope.libraryLoading = false;
                alert('题库加载失败，请稍后重试');
            });
        };

        $scope.selectedCount = function () {
            var count = 0;
            angular.forEach($scope.selectedIds, function (checked) {
                if (checked) {
                    count++;
                }
            });
            return count;
        };

        $scope.toggleAll = function (checked) {
            angular.forEach($scope.library, function (item) {
                $scope.selectedIds[item.id] = checked;
            });
        };

        $scope.copySelected = function () {
            if (!$scope.paper || !$scope.paper.id) {
                alert('没有拿到试卷信息，请从「考试管理」重新进入添加试题页面');
                return;
            }
            var ids = [];
            angular.forEach($scope.selectedIds, function (checked, id) {
                if (checked) {
                    ids.push(id);
                }
            });
            if (!ids.length) {
                alert('请先勾选要复制的题目');
                return;
            }
            $scope.copying = true;
            $http.post('/exam/v1/questions/' + $scope.paper.id + '/copy', ids).then(function (response) {
                $scope.copying = false;
                $scope.libraryResult = response.data;
                $scope.selectedIds = {};
                $scope.allSelected = false;
            }, function (error) {
                $scope.copying = false;
                alert('复制失败：' + ((error && typeof error.data === 'string' && error.data) ? error.data : '请稍后重试'));
            });
        };

        /*跳到本卷题目列表*/
        $scope.goPaperQuestions = function () {
            if ($scope.paper && $scope.paper.id) {
                $state.go('paper-questions', { paperId: $scope.paper.id });
            } else {
                $state.go('papers');
            }
        };

    }
});
