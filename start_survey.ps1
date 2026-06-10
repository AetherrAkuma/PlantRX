param()

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot"
Set-Location $root

# Check prerequisites
$python = Get-Command "python" -ErrorAction SilentlyContinue
if (-not $python) {
    Write-Host "Python not found. Make sure Python is installed and in PATH."
    Read-Host "Press Enter to exit"
    exit 1
}

$cf = Get-Command "cloudflared" -ErrorAction SilentlyContinue
if (-not $cf) {
    Write-Host "cloudflared not found. Install from: https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/"
    Write-Host "Or run: winget install cloudflare.cloudflared"
    Read-Host "Press Enter to exit"
    exit 1
}

# Activate venv
$venvActivate = Join-Path $root "venv\Scripts\Activate.ps1"
if (Test-Path $venvActivate) {
    & $venvActivate
}

# Read TUNNEL_TOKEN from .env
$token = ""
$envFile = Join-Path $root ".env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^TUNNEL_TOKEN=(.*)$') {
            $token = $matches[1].Trim()
        }
    }
}

# Start FastAPI server
Write-Host "Starting PlantRx API server..."
$serverJob = Start-Job -ScriptBlock {
    param($root)
    Set-Location $root
    $venvActivate = Join-Path $root "venv\Scripts\Activate.ps1"
    if (Test-Path $venvActivate) { & $venvActivate }
    python main.py
} -ArgumentList $root

Start-Sleep -Seconds 3

Write-Host ""
Write-Host "============================================================"
Write-Host " PlantRx server running on http://localhost:8000"
Write-Host ""

if ([string]::IsNullOrEmpty($token)) {
    Write-Host " Using quick tunnel (random URL)."
    Write-Host " Share the URL below with survey participants."
    Write-Host " Press Ctrl+C to stop."
} else {
    Write-Host " Using named tunnel with saved token."
}
Write-Host "============================================================"
Write-Host ""

try {
    if ([string]::IsNullOrEmpty($token)) {
        & cloudflared tunnel --url http://localhost:8000
    } else {
        & cloudflared tunnel run --token $token
    }
} finally {
    Write-Host ""
    Write-Host "Shutting down PlantRx server..."
    Stop-Job $serverJob -ErrorAction SilentlyContinue
    Remove-Job $serverJob -ErrorAction SilentlyContinue
    Write-Host "Done."
}
