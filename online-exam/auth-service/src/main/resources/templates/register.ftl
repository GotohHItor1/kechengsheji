<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <title>注册学生账号 · 青卷</title>
    <meta name="description" content="注册青卷学生账号，参加在线考试与练习">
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
            <span class="qj-auth-kicker"><i></i> 免费注册 · 即刻开考</span>
            <h1>注册一个账号，<br>开始你的<em>第一次练习</em>。</h1>
            <p>学生账号可用于参加老师发布的考试与模拟考试、进行在线练习，并自动记录成绩与错题。</p>
            <ul class="qj-auth-points">
                <li><i>✓</i> 考试与练习记录</li>
                <li><i>✓</i> 个人错题本</li>
                <li><i>✓</i> 成绩即时查看</li>
            </ul>
        </div>

        <div class="qj-auth-foot">© 2025 青卷 · 在线考试与练习平台</div>
    </aside>

    <main class="qj-auth-main">
        <div class="qj-auth-card">
            <span class="qj-auth-tag">创建学生账号</span>
            <h2>注册青卷</h2>
            <p class="qj-auth-sub">填写以下信息完成注册，注册后即可参加考试与练习。</p>

            <form class="qj-auth-form" action="" id="registerForm" method="post" autocomplete="off">
                <div class="qj-auth-alert is-success" id="registerSuccess" style="display: none;">
                    <strong>注册成功！正在跳转到登录页…</strong>
                </div>
                <div class="qj-auth-alert is-error" id="registerError" style="display: none;">
                    <strong>注册失败：</strong><span id="registerErrorText">请检查填写的信息。</span>
                </div>

                <div class="qj-field">
                    <label for="username">用户名</label>
                    <input type="text" class="qj-input" id="username" name="username" placeholder="用于登录，至少 2 个字符" autocomplete="username">
                </div>
                <div class="qj-field">
                    <label for="email">邮箱</label>
                    <input type="email" class="qj-input" id="email" name="email" placeholder="name@example.com" autocomplete="email">
                </div>
                <div class="qj-field">
                    <label for="password">密码</label>
                    <input type="password" class="qj-input" id="password" name="password" placeholder="至少 5 位字符" autocomplete="new-password">
                </div>
                <div class="qj-field">
                    <label for="passwordTwice">确认密码</label>
                    <input type="password" id="passwordTwice" name="passwordTwice" class="qj-input" placeholder="再次输入密码" autocomplete="new-password">
                </div>

                <button class="qj-auth-submit" id="submit" type="submit">注册并开始使用</button>
            </form>

            <p class="qj-auth-switch">已经有账号了？<a href="login">返回登录</a></p>
            <p class="qj-auth-note">
                注册即表示你同意平台的使用规范。老师账号由管理员在管理端创建并授予。
            </p>
        </div>
    </main>
</div>

<script src="js/vendor/jquery-2.2.3.min.js"></script>
<script src="js/vendor/jquery.validate.min.js"></script>
<script src="js/vendor/jquery.serializejson.min.js"></script>
<script>
    /*
     * 注册表单：
     * 1. 用户名查重改为显式请求，不再用 jQuery validate 的 remote —— 那个规则在接口异常时会
     *    永远挂着 pending，表现就是"点注册完全没反应"。
     * 2. 每一步都给按钮文案反馈，任何失败都会在页面上留下提示。
     * 3. 成功后自动跳转登录页，不再停在原地。
     */
    (function () {
        var $form = $('#registerForm');
        var $submit = $('#submit');
        var $success = $('#registerSuccess');
        var $error = $('#registerError');
        var $errorText = $('#registerErrorText');
        var submitting = false;

        function resetButton() {
            submitting = false;
            $submit.prop('disabled', false).text('注册并开始使用');
        }

        function showError(message) {
            $success.hide();
            $errorText.text(message);
            $error.show();
        }

        /* 经网关(8765)访问时跳 /login 走 SSO；直连 auth-service(8769)时用相对路径 */
        function loginUrl() {
            return window.location.port === '8769' ? 'login' : '/login';
        }

        /* 后端约定：返回 true 表示用户名可用 */
        function isUsernameAvailable(username) {
            var deferred = $.Deferred();
            $.ajax({
                url: '/auth/v1/users/register/name',
                type: 'GET',
                data: { username: username },
                dataType: 'text',
                timeout: 8000
            }).done(function (data) {
                deferred.resolve(String(data).trim() === 'true');
            }).fail(function () {
                deferred.reject();
            });
            return deferred.promise();
        }

        function doRegister(user) {
            $submit.text('注册中…');
            $.ajax({
                url: '/auth/v1/users/register',
                type: 'POST',
                contentType: 'application/json',
                dataType: 'text',
                timeout: 15000,
                data: JSON.stringify({
                    username: user.username,
                    email: user.email,
                    password: user.password
                })
            }).done(function () {
                $success.show();
                $submit.text('注册成功，正在跳转…');
                window.setTimeout(function () {
                    window.location.href = loginUrl();
                }, 1200);
            }).fail(function (xhr) {
                resetButton();
                if (xhr.status === 0) {
                    showError('无法连接服务器，请确认 auth-service(8769) 已启动。');
                } else if (xhr.status === 500 || xhr.status === 409) {
                    showError('该用户名已被占用，或保存失败，请更换用户名后重试。');
                } else if (xhr.status === 401 || xhr.status === 403) {
                    showError('没有注册权限（' + xhr.status + '），请检查 auth-service 的安全配置。');
                } else {
                    showError('服务器返回 ' + xhr.status + '，请稍后重试。');
                }
            });
        }

        $form.validate({
            rules: {
                username: {
                    required: true,
                    minlength: 2
                },
                email: {
                    required: true,
                    email: true
                },
                password: {
                    required: true,
                    minlength: 5
                },
                passwordTwice: {
                    required: true,
                    minlength: 5,
                    equalTo: "#password"
                }
            },
            messages: {
                username: {
                    required: "请输入用户名",
                    minlength: "用户名长度至少 2 个字符"
                },
                email: "请输入正确的邮箱地址",
                password: {
                    required: "请输入密码",
                    minlength: "密码长度至少 5 个字符"
                },
                passwordTwice: {
                    required: "请再次输入密码",
                    minlength: "密码长度至少 5 个字符",
                    equalTo: "两次输入的密码不一致"
                }
            },
            errorPlacement: function (error, element) {
                error.insertAfter(element);
            },
            submitHandler: function () {
                if (submitting) {
                    return false;
                }
                submitting = true;
                $error.hide();
                $success.hide();
                $submit.prop('disabled', true).text('检查用户名…');

                var user = $form.serializeJSON();
                isUsernameAvailable(user.username).done(function (available) {
                    if (!available) {
                        resetButton();
                        showError('用户名「' + user.username + '」已被使用，请换一个。');
                        return;
                    }
                    doRegister(user);
                }).fail(function () {
                    /* 查重接口异常时不阻塞注册，交给后端的唯一约束兜底 */
                    doRegister(user);
                });
                return false;
            }
        });
    })();
</script>
</body>
</html>
