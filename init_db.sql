-- PlantRx SQLite Schema Initialization

-- 1. Core Crop Management
CREATE TABLE IF NOT EXISTS crops (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE -- e.g., 'Rice', 'Tomato', 'Corn'
);

-- 2. Disease Identification
CREATE TABLE IF NOT EXISTS diseases (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    crop_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    full_description TEXT NOT NULL, -- source for FAISS indexing
    FOREIGN KEY (crop_id) REFERENCES crops(id)
);

-- 3. Clinical Treatments
CREATE TABLE IF NOT EXISTS treatments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    disease_id INTEGER NOT NULL,
    active_ingredient TEXT NOT NULL,
    dosage_rate TEXT,
    application_timing TEXT,
    frequency TEXT,
    safety_precautions TEXT,
    FOREIGN KEY (disease_id) REFERENCES diseases(id)
);

-- 4. Local Commercial Availability
CREATE TABLE IF NOT EXISTS commercial_products (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    treatment_id INTEGER NOT NULL,
    brand_name TEXT NOT NULL,
    FOREIGN KEY (treatment_id) REFERENCES treatments(id)
);

-- 4b. Clean/Curated Diseases
CREATE TABLE IF NOT EXISTS diseases_clean (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    crop_id INTEGER NOT NULL,
    name TEXT NOT NULL,
    full_description TEXT NOT NULL,
    source_ids TEXT,
    FOREIGN KEY (crop_id) REFERENCES crops(id)
);

-- 4c. Clean/Curated Treatments
CREATE TABLE IF NOT EXISTS treatments_clean (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    disease_clean_id INTEGER NOT NULL,
    active_ingredient TEXT NOT NULL,
    dosage_rate TEXT,
    application_timing TEXT,
    frequency TEXT,
    safety_precautions TEXT,
    brand_names TEXT,
    FOREIGN KEY (disease_clean_id) REFERENCES diseases_clean(id)
);

-- 5. Chemical Safety & Interaction Logic
CREATE TABLE IF NOT EXISTS incompatible_chemicals (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    chem_a TEXT NOT NULL,
    chem_b TEXT NOT NULL,
    risk_description TEXT
);

-- 5b. Flagged Diseases for Review
CREATE TABLE IF NOT EXISTS flagged_diseases_for_review (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    original_id INTEGER,
    name TEXT,
    full_description TEXT,
    crop_id INTEGER,
    flag_reason TEXT
);

-- 7. Account Management
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    hashed_password TEXT NOT NULL,
    role TEXT DEFAULT 'farmer', -- 'farmer' or 'admin'
    farm_location TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 8. System Control
CREATE TABLE IF NOT EXISTS system_settings (
    key TEXT PRIMARY KEY,
    value TEXT
);

-- Initialize Maintenance Mode to False
INSERT OR IGNORE INTO system_settings (key, value) VALUES ('maintenance_mode', 'false');

-- 6. Farm Ledger (Modified to link to users)
CREATE TABLE IF NOT EXISTS user_farm_lot_histories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER, -- Links to users.id
    crop_id INTEGER NOT NULL,
    treatment_id INTEGER NOT NULL,
    image_path TEXT, -- Local path to uploaded image
    notes TEXT, -- Farmer's diary/notes
    applied_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (crop_id) REFERENCES crops(id),
    FOREIGN KEY (treatment_id) REFERENCES treatments(id)
);


