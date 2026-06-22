@echo off
echo ========================================
echo Moving Flutter Project to Fix Build Issue
echo ========================================
echo.
echo The current path has spaces which causes Gradle build errors.
echo This script will help you move the project to a better location.
echo.
echo RECOMMENDED: Move project to C:\Projects\loginpage
echo.
echo Steps:
echo 1. Close this terminal
echo 2. Manually copy the entire 'loginpage' folder to C:\Projects\
echo 3. Open terminal in the new location
echo 4. Run: flutter pub get
echo 5. Run: flutter run
echo.
pause
