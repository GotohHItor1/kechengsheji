# ============================================================
# online-exam environment check / fix
# Run from cmd:
#   powershell -NoProfile -ExecutionPolicy Bypass -File "D:\code\idea\javacode\online-exam-master\sql\check-env.ps1"
# Optional:
#   ... -File "...\check-env.ps1" -Password "your-root-password"
#   ... -File "...\check-env.ps1" -NoFix        (read-only check)
# ============================================================

param(
    [string]$HostName = "127.0.0.1",
    [int]$Port = 3306,
    [string]$User = "root",
    [string]$Password = "123456",
    [switch]$NoFix
)

$ErrorActionPreference = "Continue"
$scriptDir = $PSScriptRoot
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }

function Section([string]$title) {
    Write-Host ""
    Write-Host ("===== " + $title + " =====")
}

Write-Host "online-exam env check  (target: $HostName`:$Port, user: $User)"
Write-Host "script dir: $scriptDir"
if ($NoFix) { Write-Host "mode: READ-ONLY (no changes)" }

# ---------- 1. mysql client ----------
Section "1. mysql client"
$mysqlExe = $null
$cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
if ($cmd) { $mysqlExe = $cmd.Source }

if (-not $mysqlExe) {
    $patterns = @(
        "$env:ProgramFiles\MySQL\MySQL Server*\bin\mysql.exe",
        "${env:ProgramFiles(x86)}\MySQL\MySQL Server*\bin\mysql.exe",
        "$env:ProgramFiles\MariaDB*\bin\mysql.exe",
        "C:\xampp\mysql\bin\mysql.exe",
        "C:\phpstudy_pro\Extensions\MySQL*\bin\mysql.exe",
        "D:\phpstudy_pro\Extensions\MySQL*\bin\mysql.exe"
    )
    foreach ($pat in $patterns) {
        $hit = Get-ChildItem -Path $pat -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { $mysqlExe = $hit.FullName; break }
    }
}

if (-not $mysqlExe) {
    Write-Host "NOT FOUND: mysql.exe"
    Write-Host ""
    Write-Host "No mysql command line client on this machine."
    Write-Host "Use Navicat / MySQL Workbench instead:"
    Write-Host "  1) run sql\00-create-databases.sql as root"
    Write-Host "  2) open database auth -> run sql\auth.sql"
    Write-Host "  3) open database exam -> run sql\exam.sql"
    return
}
Write-Host "OK: $mysqlExe"

# ---------- 2. listeners on port ----------
Section "2. processes listening on port $Port"
$net = netstat -ano | Select-String (":" + $Port + "\s")
if (-not $net) {
    Write-Host "NONE: nothing is listening on port $Port"
} else {
    foreach ($line in $net) { Write-Host ("  " + $line.Line.Trim()) }
    $pids = @()
    foreach ($line in $net) {
        $tok = ($line.Line.Trim() -split '\s+')[-1]
        if ($tok -match '^\d+$') { $pids += [int]$tok }
    }
    $pids = $pids | Sort-Object -Unique
    foreach ($procId in $pids) {
        $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
        if ($proc) { Write-Host ("  PID " + $procId + " -> " + $proc.Path) }
    }
    Write-Host ("  distinct PIDs: " + ($pids -join ","))
    if ($pids.Count -gt 1) {
        Write-Host "  WARNING: more than one process owns this port - you may have two MySQL instances."
    }
}

# ---------- 3. connect ----------
Section "3. connect + server info + databases"
$connArgs = @("-h", $HostName, "-P", "$Port", "-u", $User, "-p$Password",
              "--connect-timeout=5", "--default-character-set=utf8mb4")

$out = & $mysqlExe @connArgs "-e" "SELECT VERSION() AS version, @@port AS port, @@datadir AS datadir; SHOW DATABASES;" 2>&1
$code = $LASTEXITCODE
foreach ($l in $out) { Write-Host ("  " + $l) }
Write-Host ("  exit code: " + $code)

if ($code -ne 0) {
    Write-Host ""
    Write-Host "CONNECT FAILED. Common causes:"
    Write-Host '  error 1045 -> wrong password, re-run with -Password "your-password"'
    Write-Host "  error 2003 / 2002 -> MySQL is not running, or not on port $Port"
    return
}

# ---------- 4. presence ----------
Section "4. database and table presence"
$q = & $mysqlExe @connArgs "-N" "-B" "-e" "SELECT schema_name FROM information_schema.schemata WHERE schema_name IN ('auth','exam');" 2>$null
$present = @()
foreach ($row in $q) {
    $v = "$row".Trim()
    if ($v -ne "" -and $v -notmatch "Warning") { $present += $v }
}
$hasAuth = $present -contains "auth"
$hasExam = $present -contains "exam"
$authTxt = "NO";  if ($hasAuth) { $authTxt = "YES" }
$examTxt = "NO";  if ($hasExam) { $examTxt = "YES" }
Write-Host ("  auth database : " + $authTxt)
Write-Host ("  exam database : " + $examTxt)

function TableCount([string]$db, [string]$table) {
    $r = & $mysqlExe @connArgs "-N" "-B" "-e" "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$db' AND table_name='$table';" 2>$null
    $first = $r | Select-Object -First 1
    if ("$first" -match '^\d+$') { return [int]$first }
    return 0
}

$userTable = TableCount "auth" "user"
$paperTable = TableCount "exam" "paper"
Write-Host ("  auth.user table exists  : " + $userTable)
Write-Host ("  exam.paper table exists : " + $paperTable)

# ---------- 5. fix ----------
if ($NoFix) {
    Section "5. fix skipped (-NoFix)"
} else {
    Section "5. fix"

    if (-not $hasAuth -or -not $hasExam) {
        Write-Host "  creating databases ..."
        & $mysqlExe @connArgs "-e" 'CREATE DATABASE IF NOT EXISTS `auth` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;' 2>&1 | ForEach-Object { Write-Host ("    " + $_) }
        & $mysqlExe @connArgs "-e" 'CREATE DATABASE IF NOT EXISTS `exam` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;' 2>&1 | ForEach-Object { Write-Host ("    " + $_) }
        Write-Host ("  create databases exit code: " + $LASTEXITCODE)
    } else {
        Write-Host "  databases already exist"
    }

    if ($userTable -eq 0) {
        $file = Join-Path $scriptDir "auth.sql"
        if (Test-Path $file) {
            Write-Host "  importing auth.sql ..."
            $src = "source " + ($file -replace '\\','/')
            & $mysqlExe @connArgs "auth" "-e" $src 2>&1 | ForEach-Object { Write-Host ("    " + $_) }
            Write-Host ("  import auth.sql exit code: " + $LASTEXITCODE)
        } else {
            Write-Host ("  MISSING FILE: " + $file)
        }
    } else {
        Write-Host "  auth.user already exists, skip import"
    }

    if ($paperTable -eq 0) {
        $file = Join-Path $scriptDir "exam.sql"
        if (Test-Path $file) {
            Write-Host "  importing exam.sql ..."
            $src = "source " + ($file -replace '\\','/')
            & $mysqlExe @connArgs "exam" "-e" $src 2>&1 | ForEach-Object { Write-Host ("    " + $_) }
            Write-Host ("  import exam.sql exit code: " + $LASTEXITCODE)
        } else {
            Write-Host ("  MISSING FILE: " + $file)
        }
    } else {
        Write-Host "  exam.paper already exists, skip import"
    }
}

# ---------- 6. final report ----------
Section "6. final report"
$out2 = & $mysqlExe @connArgs "-e" "SELECT (SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='auth') AS has_auth_db, (SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='exam') AS has_exam_db, (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='auth' AND table_name='user') AS has_user_table;" 2>&1
foreach ($l in $out2) { Write-Host ("  " + $l) }

$out3 = & $mysqlExe @connArgs "-e" "SELECT COUNT(*) AS users FROM auth.user; SELECT COUNT(*) AS papers FROM exam.paper; SELECT username FROM auth.user;" 2>&1
foreach ($l in $out3) { Write-Host ("  " + $l) }
Write-Host ("  report exit code: " + $LASTEXITCODE)

Write-Host ""
Write-Host "===== DONE - copy everything above and send it back ====="
Write-Host "If users and papers are greater than 0, restart auth-service and exam-service, then log in with admin / 123456"
