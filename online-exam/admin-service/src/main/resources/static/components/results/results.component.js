'use strict';

angular.
module('results').
component('results', {
  templateUrl: 'components/results/results.template.html',
  controller: function ResultsController($scope, $http, $state, ResultsService, ErrorService) {
      $scope.data = [];
      $scope.datas = null;
      $scope.isLoading = true;
      $scope.isSearch = false;

      /* 顶部统计（真实数据，不再写死） */
      $scope.stats = { finished: 0, waiting: 0, checked: 0, average: '0.0' };

      /**
       * 刷新页面
       */
      var reloadState = function() {
          $state.reload();
      };

      /*获取成绩分析数据（按考试汇总最高/最低/平均分）*/
      var analysisPaper = function () {
        $http.get('/exam/v1/answer-papers/analysis/paper').then(function (success) {
            var papers = success.data || [];
            var data = [];
            for(var i = 0; i < papers.length; i++) {
                data.push({
                    y: papers[i].paperName,
                    /* morris 图表只认数字，后端是 double，这里再保险转一次 */
                    a: Number(papers[i].maxScore) || 0,
                    b: Number(papers[i].minScore) || 0,
                    c: Number(papers[i].averageScore) || 0
                });
            }
            $scope.data = data;
        }, function (error) {
            ErrorService.error(error);
        });
      };

      /* 顶部统计：从答卷列表算出“已交卷/待批改/已批改/平均分” */
      var loadStatistics = function () {
        $http.get('/exam/v1/answer-papers?pageIndex=1&pageSize=500').then(function (response) {
            var list = (response.data && response.data.list) ? response.data.list : [];
            var finished = 0;
            var waiting = 0;
            var checked = 0;
            var scoreSum = 0;
            var scoreCount = 0;

            angular.forEach(list, function (row) {
                if(row.finished === 'true') {
                    finished++;
                    if(row.checked === 'true') {
                        checked++;
                    } else {
                        waiting++;
                    }
                }
                if(row.score !== null && row.score !== undefined && row.score !== '') {
                    var score = Number(row.score);
                    if(!isNaN(score)) {
                        scoreSum += score;
                        scoreCount++;
                    }
                }
            });

            $scope.stats = {
                finished: finished,
                waiting: waiting,
                checked: checked,
                average: scoreCount > 0 ? (scoreSum / scoreCount).toFixed(1) : '0.0'
            };
        }, function () {
            /* 统计失败不影响下面表格和分析图 */
        });
      };

      /* 查看某份答卷的批改/详情页 */
      $scope.markPaper = function (row) {
          if(row == null) {
              return;
          }
          $state.go('markPaper', { paper: row });
      };

      /* 以分页方式获取试卷列表 */
      $scope.callServer = function callServer(tableState) {
          $scope.isLoading = true;

          var pagination = tableState.pagination;

          var start = pagination.start || 0;
          var number = pagination.number || 10;

          ResultsService.getPage(start, number, tableState).then(function(result) {
              if (result.data == null || result.data.length == 0) {
                  $scope.datas = null;
              } else {
                  $scope.datas = result.data;
              }
              tableState.pagination.numberOfPages = result.numberOfPages;
              $scope.isLoading = false;
          });
      };

      /* 搜索功能 */
      $scope.search = function() {
          $scope.isSearch = true;
          if ($scope.paperName != "") {
              $http.get("/exam/v1/answer-papers/name/" + $scope.paperName).then(function(response) {
                  if(response.data.length == 0) {
                      $scope.datas = null;
                  }else {
                      $scope.datas = response.data;
                  }
              }, function (error) {
                  ErrorService.error(error);
              });
          }else {
              reloadState();
          }
      };
      analysisPaper();
      loadStatistics();
  }
});


angular.module('results').factory('ResultsService', ['$q', '$filter', '$timeout', '$http', 'ErrorService', function($q, $filter, $timeout, $http, ErrorService) {

    var datas = [];
    function getPage(start, number, params) {
        var deferred = $q.defer();
        var filtered = params.search.predicateObject ? $filter('filter')(datas, params.search.predicateObject) : datas;
        if (params.sort.predicate) {
            filtered = $filter('orderBy')(filtered, params.sort.predicate, params.sort.reverse);
        }

        var result = null;
        var pages = null;

        $http.get('/exam/v1/answer-papers?pageIndex=' + (start / 10 + 1) + '&pageSize=' + number).then(function(response) {

            result = response.data.list;

            pages = response.data.pages;

            $timeout(function() {

                deferred.resolve({
                    data: result,
                    numberOfPages: Math.ceil(pages)
                });
            }, 500);

        }, function(error) {
            ErrorService.error(error);
        });
        return deferred.promise;
    }
    return {
        getPage: getPage
    };
}]);
