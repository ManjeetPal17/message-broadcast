# PowerShell script to uninstall and reinstall the app
Write-Host "Checking for connected devices..." -ForegroundColor Cyan

# Get device ID
$deviceOutput = flutter devices 2>&1 | Out-String
if ($deviceOutput -match "RMX3867.*android") {
    Write-Host "Device found: RMX3867" -ForegroundColor Green
    
    # Try to uninstall using adb (if available)
    Write-Host "Attempting to uninstall existing app..." -ForegroundColor Yellow
    $uninstallResult = adb uninstall com.example.loginpage 2>&1
    Write-Host $uninstallResult
    
    # Wait a moment
    Start-Sleep -Seconds 2
    
    # Now try to install
    Write-Host "Installing new app..." -ForegroundColor Yellow
    flutter run
} else {
    Write-Host "Device not found. Please connect your phone and enable USB debugging." -ForegroundColor Red
    Write-Host "Available devices:" -ForegroundColor Yellow
    flutter devices
}





