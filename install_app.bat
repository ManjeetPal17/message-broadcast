@echo off
echo Checking for connected devices...
echo.

REM Check if device is connected
flutter devices | findstr "RMX3867" >nul
if %errorlevel% neq 0 (
    echo Device RMX3867 not found. Please connect your phone.
    echo.
    flutter devices
    pause
    exit /b 1
)

echo Device found: RMX3867
echo.
echo Attempting to uninstall existing app...
adb uninstall com.example.loginpage
echo.
echo Waiting 2 seconds...
timeout /t 2 /nobreak >nul
echo.
echo Installing new app...
flutter run
pause





