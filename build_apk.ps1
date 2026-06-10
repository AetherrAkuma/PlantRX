param(
    [string]$ServerUrl = ""
)

$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"
$root = Split-Path $MyInvocation.MyCommand.Path
$mobile = Join-Path $root "mobile"
Set-Location $mobile

# Read API_BASE_URL from .env if no argument given
if ([string]::IsNullOrEmpty($ServerUrl)) {
    $envFile = Join-Path $root ".env"
    if (Test-Path $envFile) {
        Get-Content $envFile | ForEach-Object {
            if ($_ -match '^API_BASE_URL=(.*)$') {
                $ServerUrl = $matches[1].Trim().TrimEnd('/')
            }
        }
    }
}

if ([string]::IsNullOrEmpty($ServerUrl)) {
    Write-Host "Building PlantRx Android APK (dev mode - localhost:8000)..."
    & flutter build apk --release
} else {
    Write-Host "Building PlantRx Android APK (server: $ServerUrl)..."
    & flutter build apk --release --dart-define="API_BASE_URL=$ServerUrl"
}

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "APK built successfully!"
    Write-Host "Location: mobile\build\app\outputs\flutter-apk\app-release.apk"
} else {
    Write-Host ""
    Write-Host "APK build failed. Check the output above for details."
}
