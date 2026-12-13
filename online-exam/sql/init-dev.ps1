# ============================================================
# online-exam 开发库一键初始化脚本
# 作用：连接 127.0.0.1:3306，建 auth / exam 两个库，导入 sql 目录下的表结构与数据，并校验结果。
#
# 用法（在项目根目录执行）：
#   powershell -ExecutionPolicy Bypass -File .\sql\init-dev.ps1
#   powershell -ExecutionPolicy Bypass -File .\sql\init-dev.ps1 -Password "你的密码"
# ============================================================

param(
    [string]$HostName = "127.0.0.1",
    [int]$Port = 3306,
    [string]$User = "root",
    [string]$Password = "123456"
)

$ErrorActionPreference = "Stop"
$sqlDir = $PSScriptRoot
$projectRoot = Split-Path -Parent $sqlDir

function Find-MysqlClient {
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $patterns = @(
        "C:\Program Files\MySQL\MySQL Server*\bin\mysql.exe",
        "C:\Program Files (x86)\MySQL\MySQL Server*\bin\mysql.exe",
        "C:\Program Files\MariaDB*\bin\mysql.exe",
        "C:\xampp\mysql\bin\mysql.exe",
        "C:\phpstudy_pro\Extensions\MySQL*\bin\mysql.exe",
        "D:\*mysql*\bin\mysql.exe",
        "D:\phpstudy_pro\Extensions\MySQL*\bin\mysql.exe"
    )
    foreach ($p in $patterns) {
        $hit = Get-ChildItem -Path $p -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Invoke-Mysql {
    param([string]$Sql, [string]$Database)
    $mysqlArgs = @("-h", $HostName, "-P", "$Port", "-u", $User, "-p$Password", "--default-character-set=utf8mb4")
    if ($Database) { $mysqlArgs += $Database }
    $mysqlArgs += @("-e", $Sql)
    $output = & $script:mysqlExe @mysqlArgs 2>&1
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Host "  [失败] mysql 返回码 $code" -ForegroundColor Red
        $output | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkRed }
        throw "MySQL 命令执行失败"
    }
    return $output
}

Write-Host "==== online-exam 开发库初始化 ====" -ForegroundColor Cyan
Write-Host "目标：$HostName`:$Port  用户：$User"

$script:mysqlExe = Find-MysqlClient
if (-not $script:mysqlExe) {
    Write-Host "[错误] 找不到 mysql.exe。" -ForegroundColor Red
    Write-Host "  1) 把 MySQL 的 bin 目录加入 PATH（例如 C:\Program Files\MySQL\MySQL Server 8.0\bin）"
    Write-Host "  2) 或者用 Navicat / MySQL Workbench 依次执行："
    Write-Host "     sql\00-create-databases.sql  ->  在 auth 库中运行 sql\auth.sql  ->  在 exam 库中运行 sql\exam.sql"
    exit 1
}
Write-Host "客户端：$script:mysqlExe"

Write-Host "`n[1/4] 检查当前有哪些库 ..." -ForegroundColor Yellow
try {
    $dbs = Invoke-Mysql -Sql "SHOW DATABASES;"
    $dbs | ForEach-Object { Write-Host "  $_" }
} catch {
    Write-Host "[错误] 连不上 MySQL。请确认服务已启动，且账号密码正确（当前 $User / $Password）。" -ForegroundColor Red
    Write-Host "  查看 3306 端口被谁占用：Get-NetTCPConnection -LocalPort 3306 -State Listen"
    Write-Host "  修改密码参数：-Password '真实密码'"
    exit 1
}

Write-Host "`n[2/4] 创建 auth / exam 库 ..." -ForegroundColor Yellow
Invoke-Mysql -Sql "CREATE DATABASE IF NOT EXISTS ``auth`` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" | Out-Null
Invoke-Mysql -Sql "CREATE DATABASE IF NOT EXISTS ``exam`` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;" | Out-Null
Write-Host "  完成" -ForegroundColor Green

Write-Host "`n[3/4] 导入表结构与数据 ..." -ForegroundColor Yellow
$authSql = Join-Path $sqlDir "auth.sql"
$examSql = Join-Path $sqlDir "exam.sql"

Invoke-Mysql -Database "auth" -Sql "source $($authSql -replace '\\','/')" | Out-Null
Write-Host "  sql\auth.sql  -> auth 库完成" -ForegroundColor Green

Invoke-Mysql -Database "exam" -Sql "source $($examSql -replace '\\','/')" | Out-Null
Write-Host "  sql\exam.sql  -> exam 库完成" -ForegroundColor Green

Write-Host "`n[4/4] 校验 ..." -ForegroundColor Yellow
$check = Invoke-Mysql -Sql "SELECT (SELECT COUNT(*) FROM auth.user) AS auth_users, (SELECT COUNT(*) FROM exam.paper) AS exam_papers;"
$check | ForEach-Object { Write-Host "  $_" }

Write-Host "`n全部完成。现在重启 auth-service 和 exam-service，用 admin / 123456 登录。" -ForegroundColor Cyan
Write-Host "若 auth_users 为 0，说明 sql\auth.sql 没导入成功，请检查该文件是否完整。" -ForegroundColor DarkGray
