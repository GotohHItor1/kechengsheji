@echo off
title online-exam DB RESET
echo.
echo  ============================================================
echo   WARNING / 注意
echo  ============================================================
echo   This will DROP databases [auth] and [exam], then rebuild
echo   them from sql\auth.sql and sql\exam.sql.
echo.
echo   It will ONLY touch auth and exam. System schemas
echo   (mysql / sys / information_schema / performance_schema)
echo   and any other database are NOT affected.
echo.
echo   Both databases contain only demo/seed data, so nothing
echo   real is lost.
echo  ============================================================
echo.
choice /c YN /m "Continue? (Y = reset, N = cancel)"
if errorlevel 2 goto :cancel
echo.
call "%~dp0init-all.bat" reset
exit /b 0

:cancel
echo.
echo Cancelled. Nothing was changed.
pause
