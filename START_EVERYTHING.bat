@echo off
echo ========================================
echo Starting OTP Authentication System
echo ========================================
echo.

REM Check if MongoDB is running
echo [1/3] Checking MongoDB...
mongosh --eval "db.version()" >nul 2>&1
if errorlevel 1 (
    echo WARNING: MongoDB might not be running
    echo Please start MongoDB first:
    echo   - Docker: docker run -d -p 27017:27017 mongo
    echo   - Or install from: https://www.mongodb.com/try/download/community
    echo.
) else (
    echo OK: MongoDB is running
    echo.
)

REM Start backend server in new window
echo [2/3] Starting Python backend server...
start "OTP Backend Server" cmd /k "cd /d %~dp0backend && python app.py"
timeout /t 3 /nobreak >nul

REM Test backend connection
echo [3/3] Testing backend connection...
timeout /t 2 /nobreak >nul
curl http://localhost:5000/api/health >nul 2>&1
if errorlevel 1 (
    echo WARNING: Backend might not be ready yet, wait a few seconds...
) else (
    echo OK: Backend is responding
)

echo.
echo ========================================
echo Setup Complete!
echo ========================================
echo.
echo Backend server is starting in a new window.
echo Wait for "Running on http://0.0.0.0:5000" message.
echo.
echo Then run your Flutter app:
echo   flutter run
echo.
echo Press any key to exit...
pause >nul
