@echo off
setlocal
title online-exam: build init-all.sql

rem ============================================================
rem  把以下文件按顺序拼成一个可直接执行的 init-all.sql：
rem     00-header-auth.sql       建 auth 库 + USE auth
rem     auth.sql                 auth 库的全部表结构与初始数据
rem     00-header-exam.sql       建 exam 库 + USE exam
rem     exam.sql                 exam 库的全部表结构与初始数据
rem     seed-questions-recent.sql   重建演示题库（近年高考风格的历史题）
rem
rem  用二进制拼接（copy /b），不改动任何字节，中文不会乱码。
rem  生成后可以直接用任意客户端执行，或拖到 run-sql.bat 上。
rem ============================================================

set "DIR=%~dp0"
if "%DIR:~-1%"=="\" set "DIR=%DIR:~0,-1%"
set "OUT=%DIR%\init-all.sql"

set "MISSING="
for %%f in ("00-header-auth.sql" "auth.sql" "00-header-exam.sql" "exam.sql" "seed-questions-recent.sql") do (
    if not exist "%DIR%\%%~f" (
        echo [ERROR] 缺少文件: %%~f
        set "MISSING=1"
    )
)
if defined MISSING goto :end

if exist "%OUT%" del /f /q "%OUT%"

echo 正在合成 init-all.sql ...
copy /b "%DIR%\00-header-auth.sql"+"%DIR%\auth.sql"+"%DIR%\00-header-exam.sql"+"%DIR%\exam.sql"+"%DIR%\seed-questions-recent.sql" "%OUT%" >nul
if errorlevel 1 (
    echo [ERROR] 合成失败
    goto :end
)

echo.
echo 已生成: %OUT%
for %%f in ("%OUT%") do echo 文件大小: %%~zf 字节
echo.
echo 下一步（任选一种）：
echo   1) 用 Navicat / MySQL Workbench 等客户端打开它并执行（root 连接，不必先选库）
echo   2) 直接运行:  sql\run-sql.bat  "%OUT%"
echo.

:end
pause
