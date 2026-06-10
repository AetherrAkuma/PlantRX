# PlantRx — Mobile Client

Cross-platform Flutter mobile application for PlantRx, a Strategic Decision-Support System for crop disease diagnosis and agrochemical prescription.

## Architecture

- **State Management**: Provider pattern (`DiagnosisProvider`)
- **Networking**: `ApiService` HTTP client targeting the FastAPI backend
- **PDF Generation**: `PdfService` for treatment prescription reports
- **Local Storage**: SharedPreferences for history cache

## Build APK

```powershell
# From project root:
.\build_apk.ps1

# Or with custom server URL:
.\build_apk.ps1 -ServerUrl "https://your-server.com"
```

Output: `build\app\outputs\flutter-apk\app-release.apk`

## API Base URL

Configured via `--dart-define="API_BASE_URL=<url>"` during build, or read from the project root `.env` file.
