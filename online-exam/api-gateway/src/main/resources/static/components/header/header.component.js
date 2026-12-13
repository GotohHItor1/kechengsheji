'use strict';

angular.
module('header').
component('header', {
    templateUrl: 'components/header/header.template.html',
    controller: function HeaderController($scope, $http, $injector, localStorageService, $rootScope, ErrorService) {

        $scope.ueser = localStorageService.get("user");

        /*路由*/
        $scope.goHome = function() {
            $injector.get('$state').transitionTo('home');
        };

        /*退出*/
        $scope.logout = function () {
            localStorageService.remove("user");
            localStorageService.remove("authenticated");
            $scope.ueser = null;
            $scope.authenticated = false;
            $rootScope.authenticated = false;

            /* 1) 先注销网关自身的会话 */
            var gotoAuthLogout = function () {
                /*
                 * 2) 再注销 auth-service 的单点登录会话与 remember-me。
                 * 只退网关的话，下一次请求会走 SSO 被静默重新认证，
                 * 表现就是"退出后一进考试中心又回到登录状态"。
                 * /auth/logout 会经网关转发到 auth-service，无需写死端口。
                 */
                window.location.href = '/auth/logout';
            };

            $http.post('/logout').then(gotoAuthLogout, gotoAuthLogout);
        };




        /* 是否具备管理端权限（管理员 / 教师） */
        $scope.canManage = false;

        var detectRole = function (user) {
            $scope.canManage = false;
            var list = (user && user.authorities) ? user.authorities : [];
            for (var i = 0; i < list.length; i++) {
                var name = list[i] ? list[i].authority : null;
                if (name === 'ROLE:ADMIN' || name === 'ROLE:TEACHER') {
                    $scope.canManage = true;
                }
            }
        };

        var authorization = function () {
            $http.get('/auth/v1/users/me').then(function (success) {
                //认证成功
                if(success.data.username) {
                    $scope.user = success.data;
                    detectRole(success.data);
                    localStorageService.set("user", $scope.user);
                    localStorageService.set("authenticated", true);
                    $scope.authenticated = true;
                    $rootScope.authenticated = true;
                }
            }, function (error) {
                $rootScope.authenticated = false;
                localStorageService.remove("user");
                $scope.authenticated = false;
                $scope.canManage = false;
            });
        };

        /*请求认证*/
        authorization();

    }
});
