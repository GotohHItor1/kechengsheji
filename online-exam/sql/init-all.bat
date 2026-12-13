@echo off
setlocal enabledelayedexpansion
title online-exam DB init

rem ============================================================
rem  One click: create auth/exam databases and import tables + data
rem  If your MySQL root password is not 123456, change DBPASS below.
rem ============================================================
set "DBPASS=123456"

set "SQLDIR=%~dp0"
if "%SQLDIR:~-1%"=="\" set "SQLDIR=%SQLDIR:~0,-1%"

echo ========================================
echo  online-exam DB init
echo  sql dir : %SQLDIR%
echo ========================================

set "JAVAC="
set "JAVA="
for /f "delims=" %%i in ('where javac 2^>nul') do if not defined JAVAC set "JAVAC=%%i"
for /f "delims=" %%i in ('where java 2^>nul') do if not defined JAVA set "JAVA=%%i"
if not defined JAVAC if exist "D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\javac.exe" set "JAVAC=D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\javac.exe"
if not defined JAVA if exist "D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\java.exe" set "JAVA=D:\code\idea\jdk8\jdk-8.0.514.1-hotspot\bin\java.exe"

if not defined JAVAC (
    echo [ERROR] javac not found.
    echo         Put your JDK bin folder on PATH, or hardcode JAVAC in this file.
    goto :end
)
if not defined JAVA (
    echo [ERROR] java not found.
    echo         Put your JDK bin folder on PATH, or hardcode JAVA in this file.
    goto :end
)
echo javac   : %JAVAC%
echo java    : %JAVA%

set "JAR="
if defined MYSQL_JAR set "JAR=%MYSQL_JAR%"
if not defined JAR for /f "delims=" %%i in ('dir /b /s "%USERPROFILE%\.m2\repository\mysql\mysql-connector-java\mysql-connector-java-*.jar" 2^>nul') do if not defined JAR set "JAR=%%i"
if not defined JAR (
    echo [ERROR] mysql-connector-java jar not found under:
    echo         %USERPROFILE%\.m2\repository\mysql
    echo         Set it manually first:  set MYSQL_JAR=full\path\to\mysql-connector-java-5.1.46.jar
    goto :end
)
echo jdbc    : %JAR%
echo.

echo [1/2] compile InitDb.java
"%JAVAC%" -encoding UTF-8 -d "%SQLDIR%" "%SQLDIR%\InitDb.java"
if errorlevel 1 (
    echo [ERROR] compile failed, see messages above.
    goto :end
)

echo.
echo [2/2] run InitDb
"%JAVA%" -cp "%SQLDIR%;%JAR%" InitDb 127.0.0.1 3306 root %DBPASS% "%SQLDIR%" %1

:end
echo.
echo ========================================
pause
