# PlantRX System Architecture — Draw.io Diagram Guide

## Overview

Create a layered architecture diagram showing the **Mobile Client → Backend API → AI Engine → Database** flow. Use containers/boxes grouped by layer, with arrows showing data flow and protocols.

---

## Layer 1: Presentation (Mobile Client)

| Element | Label | Notes |
|---------|-------|-------|
| Box | **Flutter App** (Dart) | Main mobile application |
| Sub-box | HomeScreen | Crop selection, symptom input form |
| Sub-box | DiagnosisProvider | State management (Provider pattern) |
| Sub-box | ApiService | HTTP client, calls FastAPI endpoints |
| Sub-box | PdfService | Generates prescription PDF |
| Sub-box | Local Storage | SharedPreferences for history cache |

**Arrows out:**
- `ApiService` → **POST /diagnose** (HTTP/JSON)
- `ApiService` → **POST /auth/login** (JWT token)

---

## Layer 2: API & Auth (Backend)

| Element | Label | Notes |
|---------|-------|-------|
| Box | **FastAPI Server** (Python) | Async REST API on port 8000 |
| Sub-box | Auth Endpoints | `/auth/signup`, `/auth/login`, `/auth/me`, `/auth/logout`, refresh/password-reset |
| Sub-box | Diagnosis Endpoints | `/diagnose`, `/diagnose/v2` |
| Sub-box | Admin Endpoints | `/admin/dashboard`, CRUD for diseases/treatments/users, `/admin/rebuild-index` |
| Sub-box | History Endpoints | CRUD for `user_farm_lot_histories` |
| Sub-box | Middleware | CORS, Maintenance Mode checker |
| Box | **JWT Auth** | HS256 tokens, 30-day access, 90-day refresh, bcrypt password hashing |

**Arrows in:** ← HTTP/JSON from Flutter
**Arrows out:** → SQLite queries, → SentenceTransformer calls, → FAISS index search

---

## Layer 3: AI Engine

| Element | Label | Notes |
|---------|-------|-------|
| Box | **AIEngine** (Python) | Singleton, loaded at startup |
| Sub-box | SentenceTransformer | `all-MiniLM-L6-v2`, 384-dim embeddings |
| Sub-box | FAISS Index | `IndexFlatL2`, L2 distance search, `symptoms.index` file |
| Sub-box | Disease Mapping | `disease_mapping.npy` — maps index positions to disease IDs |

**Arrows in:** ← symptom text from FastAPI
**Arrows out:** → search results (disease_id + L2 score) back to FastAPI
**Data files:** → `symptoms.index`, `disease_mapping.npy` (on disk)

---

## Layer 4: Database

| Element | Label | Notes |
|---------|-------|-------|
| Box | **SQLite** | `plantrx.db`, file-based, zero-config |
| Table | `users` | id, full_name, email, hashed_password, role, farm_location, created_at |
| Table | `crops` | id, name ("Rice", "Tomato", "Corn") |
| Table | `diseases` / `diseases_clean` | id, name, full_description, crop_id |
| Table | `treatments` / `treatments_clean` | active_ingredient, dosage_rate, application_timing, frequency, safety_precautions |
| Table | `commercial_products` | brand_name linked to treatment_id |
| Table | `incompatible_chemicals` | chem_a, chem_b, risk_description |
| Table | `user_farm_lot_histories` | user_id, crop_id, treatment_id, image_path, notes, applied_at |
| Table | `system_settings` | key-value store (maintenance_mode, refresh tokens) |

**Arrows in:** ← SQL queries from FastAPI
**Arrows out:** → row data back to FastAPI

---

## Layer 5: External Dependencies

| Element | Label | Notes |
|---------|-------|-------|
| Box | **SentenceTransformers Model** | Pre-trained, downloaded on first run |
| Box | **Uploads Directory** | `/uploads/` — farmer images served as static files |

---

## Data Flow Arrows (Critical Path for Diagram)

Draw these numbered arrows connecting the layers:

```
[Farmer] --(1) symptom text--> [Flutter App]
    [Flutter App] --(2) POST /diagnose {crop_id, symptoms_text}--> [FastAPI]
        [FastAPI] --(3) .encode(symptoms)--> [SentenceTransformer]
            [SentenceTransformer] --(4) 384-dim vector--> [FAISS Index]
                [FAISS] --(5) top-5 (disease_ids + L2 distances)--> [FastAPI]
        [FastAPI] --(6) SELECT disease + treatment WHERE crop_id=--> [SQLite]
            [SQLite] --(7) disease name, description, treatment--> [FastAPI]
    [FastAPI] --(8) DiagnosisResponse (JSON)--> [Flutter App]
        [Flutter App] --(9) PDF generation--> [PdfService]
    [Farmer] --(10) views diagnosis + treatment prescription--> [Flutter App]
```

---

## Visual Style Suggestions

| Element | Color / Style |
|---------|--------------|
| Presentation layer | Green (#4CAF50) — rounded rects |
| API layer | Blue (#2196F3) — rounded rects |
| AI Engine layer | Purple (#9C27B0) — rounded rects |
| Database layer | Orange (#FF9800) — cylinder shape |
| External deps | Grey (#9E9E9E) — dashed border |
| Data flow arrows | Solid black with arrowhead, labeled with protocol (HTTP/JSON, SQL) |
| JAAS/JWT | Small lock icon near auth endpoints |

---

## Example Layout (Top to Bottom)

```
┌─────────────────────────────────────────┐
│         PRESENTATION LAYER              │
│  [Flutter App - Android/iOS]            │
│  ├─ HomeScreen                          │
│  ├─ DiagnosisProvider (State)           │
│  ├─ ApiService (HTTP)                   │
│  └─ PdfService                         │
└──────────────┬──────────────────────────┘
               │ HTTP/JSON (JWT Bearer)
┌──────────────▼──────────────────────────┐
│         API LAYER (FastAPI)             │
│  ├─ /auth/* (JWT, bcrypt)              │
│  ├─ /diagnose                          │
│  ├─ /admin/* (RBAC)                    │
│  ├─ /history/*                         │
│  └─ Middleware (CORS, Maintenance)      │
└──────┬──────────────────┬───────────────┘
       │ SQL queries      │ .encode() / search()
┌──────▼──────┐    ┌──────▼──────────────┐
│  SQLite     │    │  AI ENGINE           │
│  plantrx.db │    │  ├─ SentenceTransformer
│  ├─ users   │    │  └─ FAISS IndexFlatL2
│  ├─ crops   │    │     (symptoms.index)
│  ├─ diseases│    └───────────────────────
│  ├─ treatments
│  ├─ history
│  └─ settings
└─────────────┘
```

---

## What to Export

- **File format:** `.drawio` (for future editing) + `.png` or `.svg` (for documentation)
- **Include in:** Place the exported image in the project root or `docs/` folder, reference it from `system_documentation.md`
