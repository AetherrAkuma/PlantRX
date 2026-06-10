@echo off
cd /d "%~dp0"

where python >nul 2>nul
if errorlevel 1 (
    echo Python not found.
    pause
    exit /b 1
)

where cloudflared >nul 2>nul
if errorlevel 1 (
    echo cloudflared not found. Install: winget install cloudflare.cloudflared
    pause
    exit /b 1
)

if exist "venv\Scripts\activate.bat" call venv\Scripts\activate.bat

echo Starting PlantRx API server...
start /min "PlantRx API" cmd /c python main.py
timeout /t 3 /nobreak >nul

echo.
echo ============================================================
echo  Share the URL below with survey participants.
echo  Press Ctrl+C to stop.
echo ============================================================
echo.

cloudflared tunnel --url http://localhost:8000

taskkill /f /fi "WINDOWTITLE eq PlantRx API" >nul 2>nul
echo Done.
pause
