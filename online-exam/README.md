# 青卷 · 在线考试平台（online-exam）

> 课程设计作品 · 作者：**GotohHItor1**（https://github.com/GotohHItor1）

---

## 一、项目说明

本系统采用 IntelliJ IDEA 作为开发工具，基于面向对象的程序设计和微服务架构设计思想。后端使用 Java 语言，Spring Boot、Spring Cloud、MyBatis 等框架，结合 MySQL、Redis 共同完成信息的管理。

前端基于 AngularJS + jQuery + Bootstrap 3 实现，并在此基础上自建了一套「青卷」视觉设计系统：以墨蓝、宣纸米白、青玉绿与琥珀色为主色，采用圆角卡片、衬线中文标题、纸面纹理与轻量动效，覆盖学生端、管理端与登录/注册页面。

前端包含三个独立应用：

- 学生端（api-gateway/static）：首页、考试中心、练习中心、错题本、考试记录、答题页
- 管理端（admin-service/static）：考生/教师/班级、课程、试卷、题目、成绩批改、成绩分析
- 认证页面（auth-service/templates）：登录、注册、修改密码

> 说明：前端模板与样式已整体重构，所有 AngularJS 指令、路由与接口调用保持不变；同时移除了对 CDN 的依赖，改用本地 bower 组件，便于在离线答辩环境中演示。

---

## 二、功能一览

### 学生端（端口 8765）

| 模块 | 说明 |
|---|---|
| 首页 | 平台介绍、练习 / 考试入口、问题反馈 |
| 正式考试 | 按试卷作答、倒计时、交卷后客观题自动判分 |
| 模拟考试 | 与正式考试相同的作答与判分流程 |
| 在线练习 | 边练边判分，交卷立即出分与正确率 |
| 错题本 | 自动归集错题，可查看题干、选项、我的作答、正确答案与解析 |
| 我的记录 | 查看历次答卷、得分与批改状态 |
| 成绩页 | 交卷后展示得分、正确率与逐题结果 |
| 个人中心 | 资料查看、修改密码、单点退出 |

### 管理端（端口 8871）

| 模块 | 说明 |
|---|---|
| 考生管理 | 学生列表、新增、编辑、删除，按年级班级筛选 |
| 教师管理 | 教师列表与增删改 |
| 班级管理 | 年级 / 班级维护 |
| 课程管理 | 科目维护 |
| 考试管理 | 创建试卷、发布 / 回收、查看题目 |
| 题目管理 | 单题录入、**批量导入（Excel 粘贴）**、**从题库复制**、编辑 / 删除 |
| 答卷管理 | 答卷列表、按题批改主观题、自动汇总总分 |
| 成绩与分析 | 已交卷 / 待批改 / 已批改 / 平均分统计，各考试最高分、最低分、平均分柱状图，答卷明细 |
| 消息管理 | 查看 / 删除学生提交的反馈 |
| 权限管理 | 给用户分配角色（仅管理员） |

---

## 三、系统架构

系统架构图：

![系统架构](doc/系统架构.png)

系统分为 4 个微服务，分别为 Web 前台网关服务、Web 后台网关服务、授权服务、考试服务。

- **授权服务**：基于 OAuth2.0 协议，集成 Spring Cloud Security 实现单点登录功能；同时作为资源服务器，提供用户信息的管理。
- **考试服务**：作为资源服务器，提供考试信息的管理。
- **两个网关**：分别承载学生端与管理端页面，并通过 Zuul 转发 API 请求。

各服务名称和对应的端口号如下：

| 模块 | 端口 | 说明 |
|---|---|---|
| `service-registry` | 8761 | Eureka 注册中心（必须最先启动） |
| `auth-service` | 8769 | 认证授权服务，context-path 为 `/auth` |
| `exam-service` | 8872 | 考试、题目、答卷、判分业务 |
| `api-gateway` | 8765 | 学生端页面 + Zuul 网关 |
| `admin-service` | 8871 | 管理端页面 + Zuul 网关 |
| `monitor-service` | 8873 | 监控（可选） |
| `config-server` | 8870 | 配置中心（本项目未使用，可不启动） |

> 页面必须通过 `http://localhost:端口` 访问。OAuth 会话按主机名建立，用 `127.0.0.1` 或机器 IP 访问会出现登录态异常。

---

## 四、技术栈

- **后端**：Spring Boot 1.4.4、Spring Cloud Finchley.M7（Eureka / Zuul）、Spring Security OAuth2（JWT）、MyBatis + PageHelper、Druid
- **存储**：MySQL 8、Redis（缓存与 Token）
- **前端**：AngularJS 1.5 + ui-router + Bootstrap 3 / AdminLTE
- **构建**：Maven 多模块

---

## 五、环境要求

| 组件 | 版本 / 说明 |
|---|---|
| JDK | 1.8 |
| Maven | 3.6+ |
| MySQL | 8.x（默认 `127.0.0.1:3306`，账号 `root / 123456`） |
| Redis | 5.x+（默认 `127.0.0.1:6379`，无密码） |

数据库与 Redis 连接信息在各自模块的 `src/main/resources/application-development.yml` 中，可按需修改。

---

## 六、快速开始

### 1. 初始化数据库

```text
方式 A（推荐，任意 MySQL 客户端）
  sql\build-init-all.bat        → 生成 sql\init-all.sql
  用 Navicat / MySQL Workbench 打开 init-all.sql 直接执行（不需要先选库）

方式 B（无需 mysql 命令行客户端）
  sql\run-sql.bat  sql\init-all.sql
  # run-sql.bat 走 JDBC 执行；需要本机 JDK，且 .m2 中存在 mysql-connector-java
  # 若 root 密码不是 123456，改 run-sql.bat 里的 DBPASS

也可按顺序单独执行：
  sql\00-header-auth.sql → sql\auth.sql → sql\00-header-exam.sql → sql\exam.sql → sql\seed-questions-recent.sql
```

可选脚本：

| 脚本 | 作用 |
|---|---|
| `sql\fix-admin-demo-data.sql` | 给 admin 老师名下补演示学生（张三、李四） |
| `sql\check-demo-data.sql` | 检查每张试卷的题目数、缺题号、总分 |

初始化完成后会得到两个库：`auth`（用户 / 角色 / 学生 / 教师等）与 `exam`（试卷 / 题目 / 答卷 / 错题等），并内置 **4 张历史试卷、29 道题** 的演示数据。

### 2. 启动服务

```text
1) 启动 Redis
2) 启动 service-registry（8761），等待注册中心就绪
3) 启动 auth-service（8769）
4) 启动 exam-service（8872）
5) 启动 api-gateway（8765）
6) 启动 admin-service（8871）
```

在 IDEA 中运行时注意：**修改代码后先 Build / Rebuild Project 再重启服务**，否则运行的是旧的 class。

### 3. 访问

| 入口 | 地址 |
|---|---|
| 学生端 | http://localhost:8765 |
| 管理端 | http://localhost:8871 |
| Eureka 控制台 | http://localhost:8761 |

---

## 七、演示账号

| 账号 | 密码 | 角色 |
|---|---|---|
| `admin` | `123456` | ADMIN + TEACHER + STUDENT（可进管理端全部功能） |
| `test` | `123456` | TEACHER + STUDENT（可进管理端，也可当学生考试） |
| `test2` | `123456` | STUDENT（纯学生） |

---

## 八、考试流程

1. 用户在前台注册成为学生
2. 管理员在后台添加老师，系统将用户角色上升为老师
3. 老师登录管理端，创建考试、添加题目、发布考试
4. 考生登录前台参加考试、交卷
5. 老师后台批改主观题，系统自动汇总总分；学生查看成绩
6. 学生查看成绩与错题本

## 九、练习流程

1. 考生登录前台参加练习，练习完自动判分并记录错题
2. 考生查看成绩、查看错题

---

## 十、答辩演示要点

1. **管理端** → 考试管理 → 「创建考试」（或直接使用内置历史试卷）
2. 「添加试题」支持三种方式：
   - **单题录入**：填题干 / 四个选项 / 答案 / 分值
   - **批量导入**：从 Excel 复制多行粘贴（`题干 | A | B | C | D | 答案 | 分值 | 解析`，一行一题），先「解析预览」再「一键导入」
   - **从题库复制**：勾选已有题目复制到本卷
3. 回到考试管理 → **发布试卷**
4. **学生端** → 考试中心 / 练习 → 作答 → 交卷
   - 客观题交卷即自动判分；含简答题的试卷状态为「待批改」
   - 交卷后直接跳成绩页，显示得分与逐题结果
5. 学生端「错题本」查看错题与解析，「我的记录」查看得分
6. **管理端** → 答卷管理 → 批改简答题 → 系统自动汇总总分
7. **管理端** → 成绩与分析：查看已交卷 / 待批改 / 平均分统计与柱状图

内置演示试卷（初始化后可见）：

| 试卷 | 题目数 | 分值 |
|---|---|---|
| 历史期末考试（A卷） | 9 | 100 |
| 历史期末考试（B卷） | 8 | 100 |
| 历史模拟考试（一） | 7 | 50 |
| 历史单元练习（一） | 5 | 20 |

---

## 十一、Druid 监控台

```text
auth-service   http://localhost:8871/auth/druid/index.html     admin  admin
exam-service   http://localhost:8871/exam/druid/index.html     admin  admin
```

> 需先用管理端账号登录后再访问。

---

## 十二、部分界面

学生端首页

![学生端首页](doc/screenshots/student-home.png)

平台功能页

![平台功能页](doc/screenshots/student-features.png)

在线考试

![在线考试](doc/screenshots/student-exam.png)

管理端 · 考生管理

![管理端考生管理](doc/screenshots/admin-dashboard.png)

登录页

![登录页](doc/screenshots/auth-login.png)

---

## 十三、项目结构

```text
online-exam/
├── pom.xml                     聚合 POM
├── service-registry/           Eureka 注册中心
├── auth-service/               认证授权（用户、角色、学生、教师、班级、消息）
├── exam-service/               考试业务（试卷、题目、答卷、判分、错题本）
├── api-gateway/                学生端页面 + Zuul
├── admin-service/              管理端页面 + Zuul
├── monitor-service/            监控（可选）
├── config-server/              配置中心（未使用）
├── sql/                        建库建表、演示数据与初始化脚本
├── doc/                        需求、流程、架构图与部署文档、页面截图
└── fileServer/                 原项目附带的静态文件服务（未使用，可忽略）
```

---

## 十四、相对原始项目的改进

- 修复 Spring Cloud / MySQL 8 / Redis 连接相关的启动与兼容问题
- 完善 OAuth2 单点登录、统一退出、权限缓存清理
- 正式 / 模拟考试交卷后**客观题自动判分**，并自动归集错题本
- 练习交卷成绩与完成状态落库
- 题目支持**批量导入**与**从题库复制**，发布前校验题目数与题号完整性
- 成绩分析改为真实统计（已交卷口径），管理端统计卡片不再写死
- 学生端问题反馈表单补齐校验与结果提示
- 修复学生列表、用户权限列表等 MySQL 8 `ONLY_FULL_GROUP_BY` 导致的 500

---

## 十五、已知限制

- 考试限时未在服务端强制校验（刷新页面会重置倒计时，到时不强制收卷）
- 同一学生重复参加同一试卷会复用原答卷记录
- 试卷无创建者字段，教师之间未做数据隔离
- 包名与 Maven `groupId` 仍为 `com.tangyi`（历史原因，不影响运行）
- 前端第三方库位于各模块 `static/bower_components`，仓库体积较大

---

## 十六、作者

**GotohHItor1**

GitHub：https://github.com/GotohHItor1

本项目仅用于课程设计与学习交流。
