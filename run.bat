@echo off
setlocal EnableExtensions
cd /d "%~dp0"

title OpenTypeless
echo.
echo  ========================================
echo   OpenTypeless - khoi dong
echo  ========================================
echo.

where node >nul 2>&1
if errorlevel 1 (
  echo [LOI] Chua cai Node.js. Tai tai: https://nodejs.org/ ^(can ban 20+^)
  pause
  exit /b 1
)

where npm >nul 2>&1
if errorlevel 1 (
  echo [LOI] Khong tim thay npm.
  pause
  exit /b 1
)

if not exist "node_modules\" (
  echo [INFO] Chua co node_modules - dang chay npm install...
  call npm install
  if errorlevel 1 (
    echo [LOI] npm install that bai.
    pause
    exit /b 1
  )
)

REM Mode: dev (default) | quick
REM   run.bat         -> npm run tauri dev  (day du, khuyen dung)
REM   run.bat quick   -> chay binary debug neu da build + can Vite
if /i "%~1"=="quick" goto :quick

REM Giai phong cong Vite 1420 neu con process cu (tranh "Port 1420 is already in use")
call :free_port_1420

echo [INFO] Chay che do phat trien: npm run tauri dev
echo [INFO] Lan dau co the mat vai phut de compile Rust.
echo [INFO] Dong cua so nay se dung app.
echo.
call npm run tauri dev
set "EXITCODE=%ERRORLEVEL%"
echo.
if not "%EXITCODE%"=="0" (
  echo [LOI] Thoat voi ma %EXITCODE%.
  echo.
  echo Neu gap "Port 1420 is already in use":
  echo   - Dong cac cua so run.bat / tauri dev cu
  echo   - Hoac chay lai run.bat ^(script se tu giai cong 1420^)
  pause
)
exit /b %EXITCODE%

:quick
call :free_port_1420
if not exist "src-tauri\target\debug\opentypeless.exe" (
  echo [INFO] Chua co binary debug. Chuyen sang tauri dev...
  call npm run tauri dev
  exit /b %ERRORLEVEL%
)
echo [CANH BAO] Che do quick can Vite tren http://localhost:1420
echo [INFO] Mo Vite + binary debug...
start "OpenTypeless Vite" cmd /c "npm run dev"
timeout /t 3 /nobreak >nul
start "" "src-tauri\target\debug\opentypeless.exe"
echo [INFO] Da mo app. Cua so Vite van chay o terminal khac.
exit /b 0

:free_port_1420
REM Tim PID dang listen 1420 va dung (thuong la node/vite cu)
for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":1420" ^| findstr "LISTENING"') do (
  echo [INFO] Cong 1420 dang bi PID %%P chiem - dang giai phong...
  taskkill /PID %%P /F >nul 2>&1
)
exit /b 0
