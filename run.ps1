# OpenTypeless launcher (Windows)
# Usage:
#   .\run.ps1           # full tauri dev (recommended)
#   .\run.ps1 -Quick    # vite + existing debug binary
#   .\run.ps1 -Install  # npm install then tauri dev

param(
    [switch]$Quick,
    [switch]$Install
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

Write-Host ""
Write-Host " ========================================" -ForegroundColor Cyan
Write-Host "  OpenTypeless - khoi dong" -ForegroundColor Cyan
Write-Host " ========================================" -ForegroundColor Cyan
Write-Host ""

function Assert-Command($Name, $Hint) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        Write-Host "[LOI] Khong tim thay $Name. $Hint" -ForegroundColor Red
        exit 1
    }
}

Assert-Command "node" "Cai Node.js 20+: https://nodejs.org/"
Assert-Command "npm" "Cai lai Node.js de co npm."

if ($Install -or -not (Test-Path "node_modules")) {
    Write-Host "[INFO] Dang chay npm install..." -ForegroundColor Yellow
    npm install
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

function Free-Port1420 {
    $pids = Get-NetTCPConnection -LocalPort 1420 -State Listen -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty OwningProcess -Unique
    foreach ($procId in $pids) {
        Write-Host "[INFO] Cong 1420 dang bi PID $procId chiem - dang giai phong..." -ForegroundColor Yellow
        Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
    }
}

Free-Port1420

if ($Quick) {
    $exe = Join-Path $PSScriptRoot "src-tauri\target\debug\opentypeless.exe"
    if (-not (Test-Path $exe)) {
        Write-Host "[INFO] Chua co binary debug. Chuyen sang tauri dev..." -ForegroundColor Yellow
        npm run tauri dev
        exit $LASTEXITCODE
    }
    Write-Host "[INFO] Mo Vite + binary debug..." -ForegroundColor Yellow
    Start-Process npm -ArgumentList "run", "dev" -WorkingDirectory $PSScriptRoot
    Start-Sleep -Seconds 3
    Start-Process $exe
    Write-Host "[INFO] Da mo app." -ForegroundColor Green
    exit 0
}

Write-Host "[INFO] Chay: npm run tauri dev" -ForegroundColor Yellow
Write-Host "[INFO] Lan dau co the mat vai phut de compile Rust." -ForegroundColor DarkGray
Write-Host "[INFO] Dong terminal nay se dung app." -ForegroundColor DarkGray
Write-Host ""
npm run tauri dev
exit $LASTEXITCODE
