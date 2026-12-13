'use strict';

angular.module('home')
	.component('home', {
		templateUrl: 'components/home/home.template.html',
		controller: function HomeController($scope, $http, $state, localStorageService) {

			/* 反馈提交状态：用于按钮 loading 和结果提示 */
			$scope.feedback = { submitting: false, message: '', ok: false };

			/* 已登录的学生自动带出称呼和邮箱，少填两项 */
			var user = localStorageService.get('user');
			if(user) {
				$scope.name = user.username || '';
				$scope.email = user.email || '';
			}

			/**
			 * 提交反馈（首页“联系我们”表单）
			 * 原来称呼/邮箱没填时直接 return，页面毫无反应；成功后又只刷新页面，看不出是否发送成功。
			 * 这里补上：必填校验 + 邮箱格式校验 + 成功/失败提示 + 发送中禁用按钮。
			 */
			$scope.send = function () {
				var trim = function (value) {
					return (value === null || value === undefined) ? '' : String(value).replace(/^\s+|\s+$/g, '');
				};

				var name = trim($scope.name);
				var email = trim($scope.email);
				var remark = trim($scope.remark);

				if(!name) {
					$scope.feedback = { submitting: false, ok: false, message: '请先填写“你的称呼”' };
					return;
				}
				if(!email) {
					$scope.feedback = { submitting: false, ok: false, message: '请填写联系邮箱，方便老师回复你' };
					return;
				}
				if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
					$scope.feedback = { submitting: false, ok: false, message: '邮箱格式看起来不对，请检查一下' };
					return;
				}
				if(!remark) {
					$scope.feedback = { submitting: false, ok: false, message: '请填写想反馈的内容' };
					return;
				}

				$scope.feedback = { submitting: true, ok: false, message: '' };

				var contact = {
					username: name,
					email: email,
					remark: remark
				};

				$http.post('/auth/v1/contacts', contact).then(function () {
					$scope.feedback = {
						submitting: false,
						ok: true,
						message: '反馈已提交，老师会在后台「消息管理」里看到，感谢你的反馈！'
					};
					/* 提交成功后清空内容，避免重复提交 */
					$scope.remark = '';
				}, function (error) {
					var reason = '请稍后再试';
					if(error && error.data && typeof error.data === 'string') {
						reason = error.data;
					}else if(error && error.status) {
						reason = '状态码 ' + error.status;
					}
					$scope.feedback = { submitting: false, ok: false, message: '提交失败：' + reason };
				});
			};
		}
	})
