/* ==========================================================================
   青卷 · 考试管理端
   自定义布局交互：移动端抽屉、分组菜单、页面滚动提示
   ========================================================================== */
(function ($) {
    'use strict';

    var $body = $('body');

    /* 移动端导航抽屉 -------------------------------------------------------- */
    function closeSidebar() {
        $body.removeClass('qj-sidebar-open');
    }

    $(document).on('click', '#qjSidebarToggle', function (event) {
        event.preventDefault();
        $body.toggleClass('qj-sidebar-open');
    });

    $(document).on('click', '#qjSidebarMask', closeSidebar);

    $(document).on('click', '.qj-sidebar a', function () {
        closeSidebar();
    });

    $(window).on('resize', function () {
        if ($(window).width() > 991) {
            closeSidebar();
        }
    });

    /* 分组菜单折叠 ---------------------------------------------------------- */
    $(document).on('click', '.qj-nav-toggle-btn', function (event) {
        event.preventDefault();
        var $group = $(this).closest('.qj-nav-group');
        if ($group.hasClass('is-open')) {
            $group.removeClass('is-open');
        } else {
            $('.qj-nav-group').removeClass('is-open');
            $group.addClass('is-open');
        }
    });

    /* 返回顶部 -------------------------------------------------------------- */
    var $toTop = $('#qjAdminToTop');
    if ($toTop.length) {
        $(window).on('scroll', function () {
            $toTop.toggleClass('is-visible', $(window).scrollTop() > 420);
        });
        $toTop.on('click', function () {
            $('html, body').animate({ scrollTop: 0 }, 360);
        });
    }

})(jQuery);
