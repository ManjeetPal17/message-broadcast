@echo off
echo Finding your computer's IP address...
echo.
ipconfig | findstr /i "IPv4"
echo.
echo Use this IP address in lib/services/auth_service.dart
echo Change _defaultIp to your IP address shown above
pause
