<!doctype html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <title>修改密码 · 青卷</title>
    <meta name="description" content="青卷 · 修改登录密码">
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
            <span class="qj-auth-kicker"><i></i> 账号安全</span>
            <h1>定期更新密码，<br>让账号<em>更安全</em>。</h1>
            <p>建议使用字母与数字组合的密码，并避免在多个平台重复使用同一个密码。</p>
            <ul class="qj-auth-points">
                <li><i>✓</i> 修改后请使用新密码登录</li>
                <li><i>✓</i> 不要将密码告知他人</li>
            </ul>
        </div>

        <div class="qj-auth-foot">© 2025 青卷 · 在线考试与练习平台</div>
    </aside>

    <main class="qj-auth-main">
        <div class="qj-auth-card">
            <span class="qj-auth-tag">账号安全</span>
            <h2>修改密码</h2>
            <p class="qj-auth-sub">输入用户名、旧密码与新密码后提交，修改成功后需要重新登录。</p>

            <form class="qj-auth-form" id="changePasswordForm" method="post" action="api/users/change-password" autocomplete="off">
                <div class="alert qj-auth-alert alert-success fade" style="display: none;">
                    <strong>修改成功！即将跳转到登录页…</strong>
                </div>

                <div class="qj-field">
                    <label for="username">用户名</label>
                    <input id="username" name="username" type="text" class="qj-input" placeholder="请输入用户名" autocomplete="username" required>
                </div>
                <div class="qj-field">
                    <label for="oldPwd">旧密码</label>
                    <input type="password" class="qj-input" id="oldPwd" name="oldPwd" placeholder="请输入当前密码" autocomplete="current-password" required>
                </div>
                <div class="qj-field">
                    <label for="newPwd">新密码</label>
                    <input type="password" class="qj-input" id="newPwd" name="newPwd" placeholder="至少 5 位字符" autocomplete="new-password" required>
                </div>

                <button class="qj-auth-submit" type="button" onclick="changePassword()">确认修改</button>
            </form>

            <p class="qj-auth-switch"><a href="/login">返回登录</a> · <a href="/">返回考试首页</a></p>
            <p class="qj-auth-note">
                修改成功后系统将自动跳转登录页，请使用新密码重新登录。若无法修改，请联系考试管理员。
            </p>
        </div>
    </main>
</div>

<script src="js/vendor/jquery-2.2.3.min.js"></script>
<script>
    function changePassword() {
        var username = $('#username').val();
        var oldPwd = $('#oldPwd').val();
        var newPwd = $('#newPwd').val();

        if (!username || !oldPwd || !newPwd) {
            alert('请完整填写用户名、旧密码与新密码。');
            return;
        }
        if (newPwd.length < 5) {
            alert('新密码长度至少 5 个字符。');
            return;
        }

        var user = {
            "username": username,
            "oldPwd": oldPwd,
            "newPwd": newPwd
        };

        $.ajax({
            url: "/auth/v1/users/password",
            type: 'POST',
            data: JSON.stringify(user),
            contentType: 'application/json',
            success: function () {
                $(".alert-success").removeClass("in").show();
                $(".alert-success").delay(200).addClass("in").fadeOut(3000);
                setTimeout(function () {
                    window.location.href = "/";
                }, 3000);
            }
        });
    }
</script>
</body>
</html>
