# PowerShell script to move Flutter project to fix build errors
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Moving Flutter Project to Fix Build Issue" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$sourcePath = "C:\Users\Manjit Pal\Downloads\flutter_windows_3.32.1-stable\loginpage"
$targetPath = "C:\Projects\loginpage"

Write-Host "Source: $sourcePath" -ForegroundColor Yellow
Write-Host "Target: $targetPath" -ForegroundColor Yellow
Write-Host ""

# Check if source exists
if (-not (Test-Path $sourcePath)) {
    Write-Host "ERROR: Source path does not exist!" -ForegroundColor Red
    pause
    exit
}

# Create target directory if it doesn't exist
if (-not (Test-Path "C:\Projects")) {
    Write-Host "Creating C:\Projects directory..." -ForegroundColor Green
    New-Item -ItemType Directory -Path "C:\Projects" -Force | Out-Null
}

# Check if target already exists
if (Test-Path $targetPath) {
    Write-Host "WARNING: Target directory already exists!" -ForegroundColor Red
    $response = Read-Host "Do you want to overwrite it? (y/n)"
    if ($response -ne "y") {
        Write-Host "Cancelled." -ForegroundColor Yellow
        pause
        exit
    }
    Remove-Item -Path $targetPath -Recurse -Force
}

Write-Host "Copying project files..." -ForegroundColor Green
Copy-Item -Path $sourcePath -Destination $targetPath -Recurse -Force

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Project moved successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. cd C:\Projects\loginpage" -ForegroundColor White
Write-Host "2. flutter pub get" -ForegroundColor White
Write-Host "3. flutter run" -ForegroundColor White
Write-Host ""
pause
