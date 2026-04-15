@echo off
:: ─────────────────────────────────────────────────────────────────────────────
:: TailFit local dev launcher
:: 1. Starts FastAPI backend
:: 2. Sets up adb reverse so the app reaches it via 127.0.0.1:8000 over USB
:: 3. Runs Flutter on the connected Android device
:: Double-click this every time you start a dev session.
:: ─────────────────────────────────────────────────────────────────────────────
SETLOCAL
SET ROOT=%~dp0
SET BACKEND=%ROOT%backend
SET VENV=%BACKEND%\.venv\Scripts\activate.bat
SET ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe

echo.
echo [1/3] Starting FastAPI backend on port 8000...
start "TailFit Backend" cmd /k "cd /d %BACKEND% && call %VENV% && python main.py"
timeout /t 3 /nobreak >nul

echo [2/3] Setting up adb reverse tunnel (device 127.0.0.1:8000 -> PC 127.0.0.1:8000)...
"%ADB%" reverse tcp:8000 tcp:8000
IF %ERRORLEVEL% NEQ 0 (
    echo   WARNING: adb reverse failed. Make sure USB debugging is on and device is connected.
) ELSE (
    echo   adb reverse OK.
)

echo [3/3] Running Flutter app on device...
cd /d %ROOT%
call flutter run -d ZA222KF5XR

ENDLOCAL
