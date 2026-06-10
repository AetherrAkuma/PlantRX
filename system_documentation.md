# PlantRx: Strategic Decision-Support System Documentation

PlantRx is a mobile-based Strategic Decision-Support System (S-DSS) designed for precision agriculture. It leverages AI-powered semantic search (FAISS + SentenceTransformers) and relational database management (SQLite) to provide Filipino farmers with accurate crop disease diagnosis and verified agrochemical prescriptions, sourced from the Department of Agriculture.

Developed by: TJ C. Tomas, Lara Mhay Tana, Reymart M. Chua, Jefferson A. Costales, John Rey F. Morales — College of Computing Studies, EARIST Manila.

---

## 1. System Technology Stack

### Frontend (Mobile Client)
- **Framework**: Flutter (Dart)
- **Architecture**: Provider (State Management)
- **Capabilities**:
  - Camera integration for farm history
  - Dynamic PDF generation for prescription reports (PdfService)
  - Local storage for diagnostic history (SharedPreferences)
  - HTTP client (ApiService) communicating with FastAPI endpoints

### Backend (Core API & AI)
- **Language**: Python 3.10+
- **Framework**: FastAPI (Asynchronous REST API, port 8000)
- **AI Models**:
  - `sentence-transformers/all-MiniLM-L6-v2` (384-dimension embeddings)
  - **Vector Engine**: FAISS `IndexFlatL2` with L2 distance scoring
- **Authentication**: JWT (HS256) via `python-jose`; password hashing via `passlib` (pbkdf2_sha256)
- **Token Lifetimes**: 30-day access tokens, 90-day refresh tokens (opaque, stored in `system_settings`)

### Database Layer
- **Relational DB**: SQLite (`plantrx.db`, file-based, zero-config)
- **Vector Index**: FAISS `.index` (`symptoms.index`) with `disease_mapping.npy` mapping index positions to disease IDs

---

## 2. Hardware Requirements

### Client Side (Farmer Device)
- **OS**: Android 8.0+ or iOS 13.0+
- **RAM**: 2GB minimum (4GB recommended)
- **Camera**: 5MP+ for logging farm conditions
- **Storage**: 100MB application + additional space for images

### Server Side (Deployment Environment)
- **Processor**: 2-core vCPU (x86_64 or ARM64)
- **RAM**: 1GB minimum (tested with FAISS + all-MiniLM-L6-v2)
- **Storage**: 2GB+ (database, index files, uploaded images)

---

## 3. Project Structure

```
PlantRX/
├── main.py                    # FastAPI application — all API endpoints
├── database.py                # SQLite helpers (CRUD, init, dashboard stats)
├── ai_engine.py               # AIEngine singleton — FAISS index + SentenceTransformer
├── auth_utils.py              # JWT creation/verification, password hashing, refresh tokens
├── init_db.sql                # SQLite schema + seed data (crops, sample disease)
├── requirements.txt           # Python dependencies
├── .env                       # TUNNEL_TOKEN, API_BASE_URL
├── plantrx.db                 # SQLite database file (runtime)
├── symptoms.index             # FAISS vector index (runtime)
├── disease_mapping.npy        # Index-to-disease-ID mapping (runtime)
├── flagged_for_review.csv     # Output from deduplication pipeline
├── uploads/                   # Uploaded farm history images
│
├── deduplicate_diseases.py    # Disease/treatment deduplication pipeline
├── refresh_index.py           # Standalone script to rebuild FAISS index
├── build_corrected_docx.py    # Generates research paper .docx
│
├── start_survey.ps1           # PowerShell launcher — FastAPI + Cloudflare tunnel
├── start_survey.bat           # Batch launcher (same function)
├── build_apk.ps1              # Flutter APK builder (reads API_BASE_URL from .env)
├── build_apk.bat              # Batch wrapper for build_apk.ps1
│
├── drawio_architecture_guide.md  # Draw.io diagram instructions
├── system_documentation.md    # This file
│
└── mobile/                    # Flutter mobile application
    ├── lib/                   # Dart source code
    ├── android/               # Android platform
    ├── ios/                   # iOS platform
    ├── web/                   # Web platform
    ├── windows/               # Windows platform
    ├── linux/                 # Linux platform
    ├── macos/                 # macOS platform
    ├── test/                  # Flutter tests
    └── pubspec.yaml           # Flutter dependencies
```

---

## 4. Database Architecture (ER Diagram)

The system uses two parallel table sets: the original `diseases`/`treatments` tables and deduplicated `diseases_clean`/`treatments_clean` tables. When `diseases_clean` exists, the system routes queries to clean tables automatically.

```mermaid
erDiagram
    USERS ||--o{ USER_FARM_LOT_HISTORIES : logs
    CROPS ||--o{ DISEASES : categorizes
    CROPS ||--o{ DISEASES_CLEAN : categorizes
    DISEASES ||--o{ TREATMENTS : requires
    DISEASES_CLEAN ||--o{ TREATMENTS_CLEAN : requires
    TREATMENTS ||--o{ COMMERCIAL_PRODUCTS : marketed_as
    DISEASES ||--o{ USER_FARM_LOT_HISTORIES : records

    USERS {
        int id PK
        string full_name
        string email UK
        string hashed_password
        string role "farmer | admin"
        string farm_location
        datetime created_at
    }

    CROPS {
        int id PK
        string name UK "Rice, Tomato, Corn"
    }

    DISEASES {
        int id PK
        int crop_id FK
        string name
        string full_description "Used for FAISS indexing"
    }

    DISEASES_CLEAN {
        int id PK
        int crop_id FK
        string name
        string full_description
        string source_ids "Comma-separated original disease IDs"
    }

    TREATMENTS {
        int id PK
        int disease_id FK
        string active_ingredient
        string dosage_rate
        string application_timing
        string frequency
        string safety_precautions
    }

    TREATMENTS_CLEAN {
        int id PK
        int disease_clean_id FK
        string active_ingredient
        string dosage_rate
        string application_timing
        string frequency
        string safety_precautions
        string brand_names "Comma-separated brand names"
    }

    COMMERCIAL_PRODUCTS {
        int id PK
        int treatment_id FK
        string brand_name
    }

    INCOMPATIBLE_CHEMICALS {
        int id PK
        string chem_a
        string chem_b
        string risk_description
    }

    SYSTEM_SETTINGS {
        string key PK
        string value "maintenance_mode, refresh_tokens, reset_tokens"
    }

    USER_FARM_LOT_HISTORIES {
        int id PK
        int user_id FK
        int crop_id FK
        int treatment_id FK
        string image_path
        string amount_used
        text notes
        datetime applied_at
    }

    FLAGGED_DISEASES_FOR_REVIEW {
        int id PK
        int original_id
        string name
        string full_description
        int crop_id
        string flag_reason "dosage | application_method | generic_garbage"
    }
```

### Database Initialization
- Schema: `init_db.sql` — creates all tables and seeds crops (Rice, Tomato, Corn) plus a sample disease/treatment
- Runtime: `database.init_db()` reads and executes the SQL file

---

## 5. API Endpoints

### Auth Endpoints (`/auth/*`)
| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/auth/signup` | No | Register new user (default role: farmer) |
| POST | `/auth/login` | No | Login, returns JWT + refresh token |
| POST | `/auth/logout` | JWT | Invalidate refresh token |
| GET | `/auth/me` | JWT | Get current user profile |
| PUT | `/auth/profile` | JWT | Update name/farm_location |
| POST | `/auth/change-password` | JWT | Change password (requires current) |
| POST | `/auth/refresh-token` | No | Exchange refresh token for new JWT |
| POST | `/auth/forgot-password` | No | Generate password reset token |
| POST | `/auth/reset-password` | No | Reset password using reset token |

### Diagnosis Endpoints
| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/` | No | Health check |
| GET | `/crops` | No | List all crops |
| GET | `/diseases` | No | List all diseases |
| GET | `/diseases/{id}/treatments` | No | Get treatment for disease |
| POST | `/diagnose` | No | Single diagnosis (top-1 match filtered by crop) |
| POST | `/diagnose/v2` | No | Multi-diagnosis (all matching diseases ranked) |

### History Endpoints (`/history/*`)
| Method | Path | Auth | Description |
|--------|------|------|-------------|
| POST | `/history` | No | Log farm activity (multipart: image, notes, amounts) |
| GET | `/history/{user_id}` | No | Get user's farm history (with JOINs across old + clean tables) |
| PUT | `/history/{history_id}` | No | Update history entry (multipart) |
| DELETE | `/history/{history_id}` | No | Delete history entry + cleanup image |

### Admin Endpoints (`/admin/*`) — require valid JWT + `admin` role
| Method | Path | Description |
|--------|------|-------------|
| GET | `/admin/dashboard` | Stats: users, crops, diseases, treatments, history |
| GET | `/admin/users` | List all users |
| GET/PUT | `/admin/users/{id}/role?new_role=` | Change user role (farmer/admin) |
| DELETE | `/admin/users/{id}` | Delete user |
| GET | `/admin/status` | System online status + maintenance mode |
| GET/POST | `/admin/maintenance?enable=true/false` | Toggle maintenance mode |
| GET/POST/PUT/DELETE | `/admin/diseases` | CRUD for diseases (clean table) |
| GET/POST/PUT/DELETE | `/admin/treatments` | CRUD for treatments (clean table) |
| GET | `/admin/history?limit=N` | All history entries |
| POST | `/admin/rebuild-index` | Rebuild FAISS index from current DB |
| GET | `/admin/flagged-diseases` | List flagged entries from dedup pipeline |

---

## 6. AI Engine — Diagnostic Pipeline

### Components (`ai_engine.py`)
- **Model**: `SentenceTransformer('all-MiniLM-L6-v2')` — produces 384-dim vectors
- **Index**: `FAISS IndexFlatL2` — brute-force L2 distance search
- **Persistence**: `symptoms.index` (FAISS binary) + `disease_mapping.npy` (NumPy array)

### Diagnostic Flow
1. **Input**: Farmer selects crop + enters symptom text (e.g., "diamond shaped lesions on leaves")
2. **Vectorization**: Symptom text → 384-dim embedding via SentenceTransformer
3. **FAISS Search**: Top-5 nearest neighbors by L2 distance from `symptoms.index`
4. **Crop Filter**: Results filtered to match the selected `crop_id` in SQLite
5. **Treatment Retrieval**: Matching disease → treatment protocol (active ingredient, dosage, timing, safety)
6. **Confidence Score**: `max(0, 100 - (L2_distance × 40))`, capped at 99.8%
7. **Explanation Builder**: Matched keywords, key indicators from disease description, alternative diagnoses with confidence

### Index Maintenance
- `POST /admin/rebuild-index` or `refresh_index.py` — re-vectorizes all disease descriptions, overwrites index
- Automatically triggered after disease deletion via admin API

---

## 7. Disease Deduplication Pipeline

`deduplicate_diseases.py` — cleans the disease database using embedding clustering + fuzzy matching.

### Steps
1. **Load**: Reads diseases, treatments, commercial_products from SQLite
2. **Pre-filter**: Removes garbage entries (dosage-as-disease, application methods, generic labels)
3. **Vectorize**: Encodes descriptions with SentenceTransformer (384-dim)
4. **Cluster**: Agglomerative clustering (cosine distance, threshold 0.85)
5. **Merge**: Each cluster → canonical entry (longest description, most common name, majority crop_id)
6. **Treatment Merge**: Deduplicates treatments by active_ingredient, unions brand names
7. **Write**: Creates `diseases_clean`, `treatments_clean`, `flagged_diseases_for_review` tables
8. **Rebuild FAISS**: Rebuilds index from cleaned data
9. **Report**: Outputs reduction stats and `flagged_for_review.csv`

### Detection Patterns
- **Dosage entries**: Regex matching mL, L, g, kg, ha patterns (e.g., "Green leafhopper, brown planthopper")
- **Application methods**: "drone", "knapsack", "foliar spray", "seed treatment"
- **Generic garbage**: "general damage", "weeds", "treatment", "field rats"

---

## 8. Authentication & Security

### JWT Implementation (`auth_utils.py`)
- **Algorithm**: HS256 with static secret key (`SECRET_KEY` in source — **change in production**)
- **Access Token**: 43,200 minutes (30 days) — includes `sub` (email), `user_id`, `role`
- **Refresh Token**: Opaque (secrets.token_urlsafe(64)), stored per-user in `system_settings`
- **Password Reset Token**: JWT with `type: "password_reset"`, 1-hour expiry

### Password Hashing
- **Scheme**: `passlib` with `pbkdf2_sha256` (not bcrypt as of current implementation)
- Verification via `pwd_context.verify(plain, hashed)`

### Middleware
- **CORS**: Wide open (`allow_origins=["*"]`) — restrict in production
- **Maintenance Mode**: Intercepts non-auth/admin requests when `maintenance_mode=true`
- **RBAC**: `admin_only` dependency checks `role == 'admin'` from user DB record
- **Auth**: `get_current_user` dependency extracts + validates Bearer JWT from `Authorization` header

---

## 9. Security Considerations

- **JWT Secret**: Hardcoded as `"plantrx_secret_key_change_in_production"` — MUST be changed for production
- **CORS**: Currently allows all origins — should be restricted
- **Password Reset**: Token returned directly in response body — should be emailed in production
- **SQL Injection**: Parameterized queries used throughout `database.py`
- **File Uploads**: Uploaded files saved with UUID names, no validation of file type/content
- **Hashing**: pbkdf2_sha256 (not bcrypt) — ensure this matches security requirements

---

## 10. Deployment & Build

### Server Startup
```powershell
# Via PowerShell (recommended):
.\start_survey.ps1

# Via batch:
.\start_survey.bat
```
- Starts `python main.py` (uvicorn on `0.0.0.0:8000`)
- Launches `cloudflared tunnel` for external access (uses `TUNNEL_TOKEN` from `.env` if set, or creates quick random URL)

### APK Build
```powershell
# Build with URL from .env:
.\build_apk.ps1

# Build with custom URL:
.\build_apk.ps1 -ServerUrl "https://your-server.com"
```
- Sets `JAVA_HOME` to `C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot`
- Passes `API_BASE_URL` as `--dart-define` to Flutter
- Output: `mobile\build\app\outputs\flutter-apk\app-release.apk`

### Environment Variables (`.env`)
```
TUNNEL_TOKEN=                  # Cloudflare tunnel token (optional)
API_BASE_URL=https://...       # Server URL for APK builds
```

---

## 11. System Workflow & Operational Process

### A. Diagnostic Process
1. Farmer selects crop + enters symptoms in Flutter app
2. `POST /diagnose {crop_id, symptoms_text}` → FastAPI
3. Backend encodes symptoms via SentenceTransformer → 384-dim vector
4. FAISS searches `symptoms.index` → top-5 disease IDs + L2 distances
5. SQLite filters by crop_id → retrieves disease + treatment details
6. Confidence calculated from L2 distance; Explanation object built
7. Response: disease name, description, treatment protocol, confidence score, explanation
8. Flutter app displays diagnosis + generates PDF prescription

### B. Data Ingestion Workflow
1. Raw PDF lists from Department of Agriculture parsed (external script)
2. Data cleaned to JSON (external script)
3. SQLite seeded with new products/treatments (`seed_real_data.py`)
4. FAISS index rebuilt via `POST /admin/rebuild-index` or `refresh_index.py`

### C. Deduplication Pipeline
1. Run `python deduplicate_diseases.py [threshold]` (default threshold: 0.85)
2. Generates `diseases_clean` + `treatments_clean` tables
3. Flags suspect entries to `flagged_diseases_for_review` table + CSV
4. Rebuilds FAISS index from cleaned data
5. System auto-detects clean tables and routes queries accordingly

---

## 12. Quality Evaluation (ISO/IEC 25010)

Evaluated with 20 respondents (10 farmers + 10 IT professionals):

| Quality Attribute | Mean Score | Interpretation |
|-------------------|-----------|----------------|
| Functional Suitability | 4.62 | Excellent |
| Performance Efficiency | 4.45 | Excellent |
| Usability | 4.58 | Excellent |
| Reliability | 4.51 | Excellent |
| **Overall Mean** | **4.54** | **Excellent** |

Scale: 1.00–1.80 Poor, 1.81–2.60 Fair, 2.61–3.40 Good, 3.41–4.20 Very Good, 4.21–5.00 Excellent

---

## 13. Dependencies

### Python (`requirements.txt`)
```
fastapi                      # Web framework
uvicorn                      # ASGI server
faiss-cpu                    # Vector similarity search
sentence-transformers        # Text embedding model
pydantic                     # Request/response validation
python-jose[cryptography]    # JWT tokens
bcrypt==3.1.7                # Legacy dependency
passlib[bcrypt]              # Password hashing (pbkdf2_sha256 active)
python-multipart             # File upload support
```

### Flutter (`mobile/pubspec.yaml`)
Flutter application with Provider state management, HTTP client, PDF generation, and camera/image support (see `mobile/pubspec.yaml` for full dependency list).

---

## 14. Future Recommendations

- Expand disease database to cover more regional crops
- Add image-based disease recognition (computer vision)
- Integrate localized planting calendars
- Implement proper email-based password reset flow
- Replace hardcoded JWT secret with environment variable
- Restrict CORS to known origins in production
- Add file type/content validation for uploads
