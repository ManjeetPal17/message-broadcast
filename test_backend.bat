@echo off
echo Testing backend connection...
echo.
echo Trying to connect to http://localhost:5000/api/health
echo.

curl http://localhost:5000/api/health 2>nul
if errorlevel 1 (
    echo.
    echo ERROR: Backend server is not running!
    echo.
    echo Please start the backend server:
    echo   1. Open a new terminal
    echo   2. cd backend
    echo   3. python app.py
    echo.
    echo Or use: backend\start_server.bat
) else (
    echo.
    echo SUCCESS: Backend is running!
)

echo.
pause
