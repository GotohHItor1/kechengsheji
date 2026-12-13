'use strict';

angular.module('results')
    .component('results', {
        templateUrl: 'components/results/results.template.html',
        controller: function ResultsController($scope, $stateParams, $injector) {
            $scope.result = $stateParams.result;

            $scope.paper = $stateParams.paper;

            $scope.viewWrong = function () {
                $injector.get('$state').go('wrong', {
                    results: $scope.result.results
                });
            };

            /* 正式/模拟考试交卷后：跳到错题本查看本次考试的错题 */
            $scope.viewWrongs = function () {
                $injector.get('$state').go('wrongs');
            };


        }
    });
