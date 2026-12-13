'use strict';

angular.module('practiceList')
    .component('practiceList', {
        templateUrl: 'components/practiceList/practiceList.template.html',
        controller: function PracticeController($scope, $http, $injector, ErrorService, isLoginService) {

            $scope.practices = [];

            /* 试卷封面：数据库里存的是旧的 /static/img/... 地址（文件不存在），统一用默认封面 */
            $scope.paperCover = function (paper) {
                if(paper && paper.avatar && paper.avatar.indexOf('/static/') < 0) {
                    return paper.avatar;
                }
                return 'img/solve1.png';
            };

            /**
             * 获取练习
             */
            var getPracticeList = function () {
                $http.get('/exam/v1/papers/type/practice' ).then(function (success) {
                    if(success.data) {
                        $scope.practices = success.data.list;
                    }
                }, function (error) {
                    $scope.practices = {};
                    ErrorService.error(error);
                });
            };

            /*参加练习*/
            $scope.joinPractice = function (practice) {
                $injector.get('$state').go('practice', {
                    practice: practice
                });
            };

            //检测是否登录
            if(!isLoginService.isLogin()) {
                return;
            }
            getPracticeList();
        }
    });
