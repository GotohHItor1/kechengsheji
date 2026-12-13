### 项目说明

本系统采用 IntelliJ IDEA 作为开发工具，基于面向对象的程序设计和微服务架构设计思想。后端使用 Java 语言，Spring Boot、Spring Cloud、MyBatis 等框架，结合 MySQL、Redis 共同完成信息的管理。

前端基于 AngularJS + jQuery + Bootstrap 3 实现，并在此基础上自建了一套「青卷」视觉设计系统：以墨蓝、宣纸米白、青玉绿与琥珀色为主色，采用圆角卡片、衬线中文标题、纸面纹理与轻量动效，覆盖学生端、管理端与登录/注册页面。

前端包含三个独立应用：

- 学生端（api-gateway/static）：首页、考试中心、练习中心、错题本、考试记录、答题页
- 管理端（admin-service/static）：考生/教师/班级、课程、试卷、题目、成绩批改、成绩分析
- 认证页面（auth-service/templates）：登录、注册、修改密码

> 说明：前端模板与样式已整体重构，所有 AngularJS 指令、路由与接口调用保持不变；同时移除了对 CDN 的依赖，改用本地 bower 组件，便于在离线答辩环境中演示。

### 系统架构

系统架构图

![image](doc/系统架构.png)

系统分为4个微服务，分别为Web前台网关服务，Web后台网关服务，授权服务，考试服务。

授权服务：
    
    基于OAuth2.0协议，集成Spring cloud security实现单点登录功能。同时作为资源服务器，提供用户信息的管理。

考试服务：
    
    作为资源服务器，提供考试信息的管理。

各服务名称和对应的端口号如下：

		service-registry		8761
		admin-server			8871
		api-gateway				8765
		auth-service			8769
		config-server			8870
		config-client			8872
		monitor-service			8873
		cache-service			8874

### 各服务 druid 监控台地址、用户名、密码

    auth-service   http://localhost:8871/auth/druid/index.html     admin           admin
    
    exam-service   http://localhost:8871/exam/druid/index.html     admin           admin


### 用户名、密码、角色

    admin               123456          管理员
    
    test                123456          学生，老师
    
    test1               123456          学生


### 考试流程：

1. 用户前台注册成为学生

2. 管理员后台添加老师，系统将该用户角色上升为老师

3. 老师登录，添加考试,添加题目，发布考试

4. 考生登录前台参加考试，交卷

5. 老师后台批改试卷，查看成绩

6. 考试查看成绩

### 练习流程：

1. 考生登录前台参加练习，练习完自动判分，记录错题

2. 考生查看成绩，查看错题

### 部分界面

学生端首页

![image](doc/screenshots/student-home.png)

平台功能页

![image](doc/screenshots/student-features.png)

在线考试

![image](doc/screenshots/student-exam.png)

管理端 · 考生管理

![image](doc/screenshots/admin-dashboard.png)

登录页

![image](doc/screenshots/auth-login.png)

***




