/*
 * 青卷 · 在线考试与练习平台
 * 站点交互：顶部导航、滚动状态、返回顶部、账号菜单
 */
(function ($) {
    'use strict';

    var $body = $('body');

    /* 导航滚动状态 ---------------------------------------------------------- */
    function updateHeaderState() {
        var scrolled = $(window).scrollTop() > 8;
        $('.qj-header').toggleClass('is-scrolled', scrolled);
        $('.qj-scrolltop').toggleClass('is-visible', $(window).scrollTop() > 520);
    }

    $(window).on('scroll', updateHeaderState);
    updateHeaderState();

    /* 移动端导航 ------------------------------------------------------------ */
    $(document).on('click', '#qjNavToggle', function (e) {
        e.preventDefault();
        $body.toggleClass('qj-nav-open');
    });

    $(document).on('click', '.qj-nav a', function () {
        $body.removeClass('qj-nav-open');
    });

    $(document).on('click', function (e) {
        if (!$body.hasClass('qj-nav-open')) { return; }
        if ($(e.target).closest('.qj-nav, #qjNavToggle').length) { return; }
        $body.removeClass('qj-nav-open');
    });

    $(window).on('resize', function () {
        if ($(window).width() > 991) {
            $body.removeClass('qj-nav-open');
        }
    });

    /* 返回顶部 -------------------------------------------------------------- */
    $(document).on('click', '.qj-scrolltop', function () {
        $('html, body').animate({ scrollTop: 0 }, 420);
    });

    /* 修改密码 -------------------------------------------------------------- */
    function flash(selector) {
        var $el = $(selector);
        $el.removeClass('in').show();
        $el.delay(150).addClass('in').fadeOut(2400);
    }

    $(document).on('submit', '#changePwdForm', function (event) {
        event.preventDefault();

        var user = $('#changePwdForm').serializeJSON();
        if (!user.oldPwd || !user.newPwd || !user.newPwdTwice) {
            return false;
        }
        if (user.newPwd !== user.newPwdTwice) {
            window.alert('两次输入的新密码不一致，请重新输入。');
            return false;
        }

        $.ajax({
            url: '/auth/v1/users/password',
            type: 'POST',
            contentType: 'application/json',
            data: JSON.stringify({ oldPwd: user.oldPwd, newPwd: user.newPwd, newPwdTwice: user.newPwdTwice }),
            success: function () {
                flash('#changePwdForm .save-success');
                $('#changePwdForm').find('input[type="password"]').val('');
            },
            error: function () {
                flash('#changePwdForm .save-fail');
            }
        });
        return false;
    });

})(jQuery);
