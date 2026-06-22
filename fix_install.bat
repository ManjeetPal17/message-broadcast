@echo off
echo ========================================
echo   App Installation Fix Script
echo ========================================
echo.

REM Step 1: Check if device is connected
echo [1/4] Checking for connected devices...
flutter devices | findstr "RMX3867" >nul
if %errorlevel% neq 0 (
    echo.
    echo ERROR: Device RMX3867 not found or offline!
    echo.
    echo Please:
    echo   1. Connect your phone via USB
    echo   2. Enable USB debugging on your phone
    echo   3. Accept "Allow USB debugging" prompt
    echo   4. Run this script again
    echo.
    flutter devices
    pause
    exit /b 1
)

echo Device found: RMX3867
echo.

REM Step 2: Try to uninstall using ADB
echo [2/4] Attempting to uninstall existing app...
echo.

REM Try to find ADB in common locations
set ADB_PATH=
if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" (
    set ADB_PATH=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
) else if exist "%USERPROFILE%\AppData\Local\Android\Sdk\platform-tools\adb.exe" (
    set ADB_PATH=%USERPROFILE%\AppData\Local\Android\Sdk\platform-tools\adb.exe
) else if exist "C:\Android\Sdk\platform-tools\adb.exe" (
    set ADB_PATH=C:\Android\Sdk\platform-tools\adb.exe
)

if defined ADB_PATH (
    echo Found ADB at: %ADB_PATH%
    "%ADB_PATH%" uninstall com.example.loginpage
    echo.
    echo Waiting 3 seconds...
    timeout /t 3 /nobreak >nul
) else (
    echo ADB not found in common locations.
    echo.
    echo Please manually uninstall the app from your phone:
    echo   Settings ^> Apps ^> loginpage ^> Uninstall
    echo.
    echo Press any key after uninstalling...
    pause >nul
)

echo.

REM Step 3: Clean build
echo [3/4] Cleaning previous build...
flutter clean >nul 2>&1
echo Done.
echo.

REM Step 4: Install new app
echo [4/4] Installing new app...
echo.
flutter run

pause





