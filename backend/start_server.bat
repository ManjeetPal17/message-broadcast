@echo off
echo ========================================
echo Starting OTP Authentication Backend
echo ========================================
echo.
echo Checking MongoDB connection...
echo.

cd /d "%~dp0"

REM Check if Python is installed
python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python is not installed or not in PATH
    echo Please install Python from https://www.python.org/
    pause
    exit /b 1
)

REM Check if virtual environment exists
if not exist "venv\" (
    echo Creating virtual environment...
    python -m venv venv
)

REM Activate virtual environment
call venv\Scripts\activate.bat

REM Install dependencies if needed
if not exist "venv\Lib\site-packages\flask" (
    echo Installing dependencies...
    pip install -r requirements.txt
)

REM Check if .env exists
if not exist ".env" (
    echo Creating .env file from .env.example...
    copy .env.example .env
)

echo.
echo Starting Flask server on http://0.0.0.0:5000
echo.
echo IMPORTANT: Make sure MongoDB is running!
echo - Download from: https://www.mongodb.com/try/download/community
echo - Or use Docker: docker run -d -p 27017:27017 mongo
echo.
echo Press Ctrl+C to stop the server
echo ========================================
echo.

python app.py

pause
