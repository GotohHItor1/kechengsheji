@echo off
setlocal enabledelayedexpansion
title online-exam: run sql file

rem ============================================================
rem  执行一个 .sql 文件（无需 mysql 客户端，走 JDBC）
rem
rem  用法：
rem     run-sql.bat  sql\seed-questions-recent.sql
rem     或者把 .sql 文件直接拖到这个 bat 图标上
rem
rem  如果 root 密码不是 123456，改下面的 DBPASS
rem ============================================================
set "DBPASS=123456"

set "SQLFILE=%~1"
if "%SQLFILE%"=="" (
    echo  用法: run-sql.bat ^<sql文件路径^>
    echo  例如: run-sql.bat "%~dp0fix-practice-questions.sql"
    echo.
    set /p "SQLFILE=请输入 sql 文件路径: "
)

if "%SQLFILE%"=="" (
    echo 没有指定 sql 文件，退出。
    goto :end
)

set "SQLDIR=%~dp0"
if "%SQLDIR:~-1%"=="\" set "SQLDIR=%SQLDIR:~0,-1%"

echo ========================================
echo  sql file : %SQLFILE%
echo  sql dir  : %SQLDIR%
echo ========================================

set "JAVAC="
set "JAVA="
for /f "delims=" %%i in ('where javac 2^>nul') do if not defined JAVAC set "JAVAC=%%i"
for /f "delims=" %%i in ('where java 2^>nul') do if not defined JAVA set "JAVA=%%i"
if not defined JAVAC if exist "D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\javac.exe" set "JAVAC=D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\javac.exe"
if not defined JAVA if exist "D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\java.exe" set "JAVA=D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\java.exe"

if not defined JAVAC (
    echo [ERROR] javac not found. Put your JDK bin on PATH.
    goto :end
)
if not defined JAVA (
    echo [ERROR] java not found. Put your JDK bin on PATH.
    goto :end
)

set "JAR="
if defined MYSQL_JAR set "JAR=%MYSQL_JAR%"
rem 注意：要排除 -sources.jar / -javadoc.jar，否则会拿到只有源码没有 class 的包
if not defined JAR for /f "delims=" %%i in ('dir /b /s "%USERPROFILE%\.m2\repository\mysql\mysql-connector-java\mysql-connector-java-*.jar" 2^>nul ^| findstr /i /v /c:"-sources.jar" /c:"-javadoc.jar"') do if not defined JAR set "JAR=%%i"
if not defined JAR (
    echo [ERROR] mysql-connector-java jar not found under:
    echo         %USERPROFILE%\.m2\repository\mysql
    echo         Set it manually:  set MYSQL_JAR=full\path\to\mysql-connector-java-5.1.46.jar
    goto :end
)

echo [1/2] compile RunSql.java
"%JAVAC%" -encoding UTF-8 -d "%SQLDIR%" "%SQLDIR%\RunSql.java"
if errorlevel 1 (
    echo [ERROR] compile failed.
    goto :end
)

echo.
echo [2/2] run
"%JAVA%" -cp "%SQLDIR%;%JAR%" RunSql "%SQLFILE%" 127.0.0.1 3306 root %DBPASS%

:end
echo.
echo ========================================
pause
