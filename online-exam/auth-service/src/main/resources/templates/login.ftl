<!doctype html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <title>登录 · 青卷</title>
    <meta name="description" content="青卷 · 在线考试与练习平台登录入口">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="icon" type="image/svg+xml" href="img/logo-qingjuan.svg">
    <link rel="stylesheet" href="css/qingjuan-auth.css">
</head>
<body class="qj-auth-body">

<div class="qj-auth">
    <aside class="qj-auth-aside">
        <a class="qj-auth-brand" href="/">
            <img src="img/logo-qingjuan.svg" alt="青卷">
            <span>
                <strong>青卷</strong>
                <small>Qingjuan Exam</small>
            </span>
        </a>

        <div class="qj-auth-quote">
            <span class="qj-auth-kicker"><i></i> 在线考试 · 练习 · 分析</span>
            <h1>把每一次考试，<br>变成<em>清晰的成长</em>。</h1>
            <p>登录后继续参加考试与练习，查看成绩、批改状态和错题记录，让每一次作答都有迹可循。</p>
            <ul class="qj-auth-points">
                <li><i>✓</i> 答题实时保存</li>
                <li><i>✓</i> 客观题即时判分</li>
                <li><i>✓</i> 错题自动归集</li>
            </ul>
        </div>

        <div class="qj-auth-foot">© 2025 青卷 · 在线考试与练习平台</div>
    </aside>

    <main class="qj-auth-main">
        <div class="qj-auth-card">
            <span class="qj-auth-tag">学生 / 教师登录</span>
            <h2>欢迎回来</h2>
            <p class="qj-auth-sub">使用你的青卷账号登录，继续未完成的考试与练习。</p>

            <div class="qj-auth-alert is-error" id="loginAlert" style="display: none;"></div>

            <form class="qj-auth-form" method="post" action="login" role="login" id="loginForm" autocomplete="on">
                <div class="qj-field">
                    <label for="username">用户名</label>
                    <input id="username" name="username" type="text" class="qj-input" placeholder="请输入用户名" autocomplete="username">
                </div>
                <div class="qj-field">
                    <label for="password">密码</label>
                    <input id="password" name="password" type="password" class="qj-input" placeholder="请输入密码" autocomplete="current-password">
                </div>

                <input type="checkbox" name="remember-me" checked class="qj-hidden" aria-hidden="true">

                <button type="submit" class="qj-auth-submit">登录青卷</button>
            </form>

            <p class="qj-auth-switch">还没有账号？<a href="register">立即注册</a></p>

            <div class="qj-auth-divider">安全登录</div>
            <p class="qj-auth-note">
                登录即表示你同意遵守平台使用规范。忘记密码可通过「修改密码」页面重置，或联系考试管理员。
            </p>
            <div class="qj-auth-links">
                <a href="change-password">忘记密码？</a>
                <a href="/">返回考试首页</a>
            </div>
        </div>
    </main>
</div>

<script src="js/vendor/jquery-2.2.3.min.js"></script>
<script src="js/vendor/jquery.validate.min.js"></script>
<script>
    /*
     * 登录表单：把失败原因直接显示在页面上，并在提交期间给出"登录中…"状态。
     * 之前的版本登录失败后只是静默地重新渲染同一个页面，看起来就像"卡在登录页"。
     */
    (function () {
        var $form = $('#loginForm');
        var $submit = $form.find('.qj-auth-submit');
        var $alert = $('#loginAlert');
        var submitTimer = null;

        function showAlert(message, type) {
            $alert.removeClass('is-error is-success')
                .addClass(type === 'success' ? 'is-success' : 'is-error')
                .text(message)
                .show();
        }

        var query = window.location.search || '';
        if (/(^\?|&)error(=|&|$)/.test(query)) {
            showAlert('用户名或密码错误，请重新输入。', 'error');
        } else if (/(^\?|&)logout(=|&|$)/.test(query)) {
            showAlert('你已退出登录。', 'success');
        }

        $form.validate({
            rules: {
                username: { required: true },
                password: { required: true }
            },
            messages: {
                username: { required: "请输入用户名" },
                password: { required: "请输入密码" }
            },
            errorPlacement: function (error, element) {
                error.insertAfter(element);
            }
        });

        $form.on('submit', function () {
            if (!$form.valid()) {
                return;
            }
            $submit.prop('disabled', true).text('登录中…');
            /* 服务无响应时不至于一直停在"登录中…" */
            submitTimer = window.setTimeout(function () {
                $submit.prop('disabled', false).text('登录青卷');
                showAlert('登录请求超时，请检查 auth-service(8769) 与注册中心是否正常。', 'error');
            }, 15000);
            window.addEventListener('pageshow', function () {
                window.clearTimeout(submitTimer);
            });
        });
    })();
</script>
</body>
</html>
