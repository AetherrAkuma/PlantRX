import sqlite3
import os

DB_PATH = "plantrx.db"
SCHEMA_PATH = "init_db.sql"

def get_db_connection():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn

def init_db():
    """Initializes the database using the SQL schema file."""
    if not os.path.exists(SCHEMA_PATH):
        print(f"Error: {SCHEMA_PATH} not found.")
        return

    with open(SCHEMA_PATH, 'r') as f:
        schema_sql = f.read()

    conn = get_db_connection()
    try:
        conn.executescript(schema_sql)
        conn.commit()
        print("Database initialized successfully.")
    except Exception as e:
        print(f"Error initializing database: {e}")
    finally:
        conn.close()

def get_crops():
    conn = get_db_connection()
    crops = conn.execute("SELECT * FROM crops").fetchall()
    conn.close()
    return [dict(row) for row in crops]

def get_disease_by_id(disease_id: int):
    conn = get_db_connection()
    disease = conn.execute("SELECT * FROM diseases WHERE id = ?", (disease_id,)).fetchone()
    conn.close()
    return dict(disease) if disease else None

def get_treatment_details(disease_id: int):
    conn = get_db_connection()
    # Join treatment with products
    query = """
    SELECT t.*, cp.brand_name 
    FROM treatments t
    LEFT JOIN commercial_products cp ON t.id = cp.treatment_id
    WHERE t.disease_id = ?
    """
    treatment = conn.execute(query, (disease_id,)).fetchone()
    conn.close()
    return dict(treatment) if treatment else None

def get_user_by_email(email: str):
    conn = get_db_connection()
    user = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
    conn.close()
    return dict(user) if user else None

def create_user(full_name: str, email: str, hashed_password: str, farm_location: str = None):
    conn = get_db_connection()
    try:
        cursor = conn.execute(
            "INSERT INTO users (full_name, email, hashed_password, farm_location) VALUES (?, ?, ?, ?)",
            (full_name, email, hashed_password, farm_location)
        )
        conn.commit()
        user_id = cursor.lastrowid
        conn.close()
        return user_id
    except sqlite3.IntegrityError:
        conn.close()
        return None
    except Exception as e:
        conn.close()
        raise e

def get_all_users():
    conn = get_db_connection()
    users = conn.execute("SELECT id, full_name, email, role, farm_location, created_at FROM users").fetchall()
    conn.close()
    return [dict(u) for u in users]

def update_user_role(user_id: int, new_role: str):
    conn = get_db_connection()
    conn.execute("UPDATE users SET role = ? WHERE id = ?", (new_role, user_id))
    conn.commit()
    conn.close()

def update_user_profile(user_id: int, full_name: str, farm_location: str):
    conn = get_db_connection()
    conn.execute(
        "UPDATE users SET full_name = ?, farm_location = ? WHERE id = ?",
        (full_name, farm_location, user_id)
    )
    conn.commit()
    conn.close()

def update_user_password(user_id: int, hashed_pw: str):
    conn = get_db_connection()
    conn.execute("UPDATE users SET hashed_password = ? WHERE id = ?", (hashed_pw, user_id))
    conn.commit()
    conn.close()

def set_system_setting(key: str, value: str):
    conn = get_db_connection()
    conn.execute("INSERT OR REPLACE INTO system_settings (key, value) VALUES (?, ?)", (key, value))
    conn.commit()
    conn.close()

def get_system_setting(key: str):
    conn = get_db_connection()
    setting = conn.execute("SELECT value FROM system_settings WHERE key = ?", (key,)).fetchone()
    conn.close()
    return setting['value'] if setting else None

def get_all_diseases():
    conn = get_db_connection()
    if get_diseases_clean_enabled():
        diseases = conn.execute(
            "SELECT id, name, full_description, crop_id, source_ids FROM diseases_clean"
        ).fetchall()
    else:
        diseases = conn.execute("SELECT id, name, full_description FROM diseases").fetchall()
    conn.close()
    return [dict(row) for row in diseases]

def check_incompatibility(active_ingredients: list):
    """Checks if any two active ingredients in the list are incompatible."""
    if len(active_ingredients) < 2:
        return None
    
    conn = get_db_connection()
    # This is a simple check; in reality, we'd check all pairs
    for i in range(len(active_ingredients)):
        for j in range(i + 1, len(active_ingredients)):
            query = """
            SELECT * FROM incompatible_chemicals 
            WHERE (chem_a = ? AND chem_b = ?) OR (chem_a = ? AND chem_b = ?)
            """
            result = conn.execute(query, (active_ingredients[i], active_ingredients[j], active_ingredients[j], active_ingredients[i])).fetchone()
            if result:
                conn.close()
                return dict(result)
    
    conn.close()
    return None

# ── Clean table helpers ────────────────────────────────────────────────

def table_exists(name: str) -> bool:
    conn = get_db_connection()
    row = conn.execute(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        (name,)
    ).fetchone()
    conn.close()
    return row is not None

def get_diseases_clean_enabled() -> bool:
    return table_exists("diseases_clean")

def get_all_diseases_clean():
    if not get_diseases_clean_enabled():
        return get_all_diseases()
    conn = get_db_connection()
    diseases = conn.execute(
        "SELECT id, name, full_description, crop_id, source_ids FROM diseases_clean"
    ).fetchall()
    conn.close()
    return [dict(row) for row in diseases]

def get_disease_clean_by_id(disease_id: int):
    if not get_diseases_clean_enabled():
        return get_disease_by_id(disease_id)
    conn = get_db_connection()
    disease = conn.execute(
        "SELECT * FROM diseases_clean WHERE id = ?", (disease_id,)
    ).fetchone()
    conn.close()
    return dict(disease) if disease else None

def get_treatment_details_clean(disease_id: int):
    if not get_diseases_clean_enabled():
        return get_treatment_details(disease_id)
    conn = get_db_connection()
    query = """
    SELECT t.* FROM treatments_clean t
    WHERE t.disease_clean_id = ?
    """
    treatments = conn.execute(query, (disease_id,)).fetchall()
    conn.close()
    return [dict(t) for t in treatments] if treatments else []

# ── Admin dashboard functions ──────────────────────────────────────────

def get_dashboard_stats():
    conn = get_db_connection()
    user_count = conn.execute("SELECT COUNT(*) FROM users").fetchone()[0]
    crop_count = conn.execute("SELECT COUNT(*) FROM crops").fetchone()[0]
    history_count = conn.execute("SELECT COUNT(*) FROM user_farm_lot_histories").fetchone()[0]
    incompat_count = conn.execute("SELECT COUNT(*) FROM incompatible_chemicals").fetchone()[0]

    if get_diseases_clean_enabled():
        disease_count = conn.execute("SELECT COUNT(*) FROM diseases_clean").fetchone()[0]
        treatment_count = conn.execute("SELECT COUNT(*) FROM treatments_clean").fetchone()[0]
    else:
        disease_count = conn.execute("SELECT COUNT(*) FROM diseases").fetchone()[0]
        treatment_count = conn.execute("SELECT COUNT(*) FROM treatments").fetchone()[0]

    conn.close()
    return {
        "total_users": user_count,
        "total_crops": crop_count,
        "total_diseases": disease_count,
        "total_treatments": treatment_count,
        "total_history_entries": history_count,
        "total_incompatible_chemicals": incompat_count,
        "using_clean_tables": get_diseases_clean_enabled(),
    }

def get_recent_history(limit: int = 20):
    conn = get_db_connection()
    query = """
    SELECT h.*, u.full_name as user_name, c.name as crop_name
    FROM user_farm_lot_histories h
    LEFT JOIN users u ON h.user_id = u.id
    LEFT JOIN crops c ON h.crop_id = c.id
    ORDER BY h.applied_at DESC
    LIMIT ?
    """
    rows = conn.execute(query, (limit,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

def get_history_by_date_range(start_date: str, end_date: str):
    conn = get_db_connection()
    query = """
    SELECT h.*, u.full_name as user_name, c.name as crop_name
    FROM user_farm_lot_histories h
    LEFT JOIN users u ON h.user_id = u.id
    LEFT JOIN crops c ON h.crop_id = c.id
    WHERE DATE(h.applied_at) >= ? AND DATE(h.applied_at) <= ?
    ORDER BY h.applied_at DESC
    """
    rows = conn.execute(query, (start_date, end_date)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

def get_user_by_id(user_id: int):
    conn = get_db_connection()
    user = conn.execute(
        "SELECT id, full_name, email, role, farm_location, created_at FROM users WHERE id = ?",
        (user_id,)
    ).fetchone()
    conn.close()
    return dict(user) if user else None

def delete_user(user_id: int):
    conn = get_db_connection()
    conn.execute("DELETE FROM users WHERE id = ?", (user_id,))
    conn.commit()
    conn.close()

def add_disease_clean(crop_id: int, name: str, full_description: str):
    conn = get_db_connection()
    cur = conn.execute(
        "INSERT INTO diseases_clean (crop_id, name, full_description) VALUES (?, ?, ?)",
        (crop_id, name, full_description)
    )
    conn.commit()
    new_id = cur.lastrowid
    conn.close()
    return new_id

def update_disease_clean(disease_id: int, crop_id: int, name: str, full_description: str):
    conn = get_db_connection()
    conn.execute(
        "UPDATE diseases_clean SET crop_id=?, name=?, full_description=? WHERE id=?",
        (crop_id, name, full_description, disease_id)
    )
    conn.commit()
    conn.close()

def delete_disease_clean(disease_id: int):
    conn = get_db_connection()
    conn.execute("DELETE FROM treatments_clean WHERE disease_clean_id = ?", (disease_id,))
    conn.execute("DELETE FROM diseases_clean WHERE id = ?", (disease_id,))
    conn.commit()
    conn.close()

def add_treatment_clean(disease_clean_id: int, active_ingredient: str,
                        dosage_rate: str = None, application_timing: str = None,
                        frequency: str = None, safety_precautions: str = None,
                        brand_names: str = None):
    conn = get_db_connection()
    cur = conn.execute(
        "INSERT INTO treatments_clean (disease_clean_id, active_ingredient, dosage_rate, "
        "application_timing, frequency, safety_precautions, brand_names) "
        "VALUES (?, ?, ?, ?, ?, ?, ?)",
        (disease_clean_id, active_ingredient, dosage_rate,
         application_timing, frequency, safety_precautions, brand_names)
    )
    conn.commit()
    new_id = cur.lastrowid
    conn.close()
    return new_id

def update_treatment_clean(treatment_id: int, disease_clean_id: int,
                           active_ingredient: str, dosage_rate: str = None,
                           application_timing: str = None, frequency: str = None,
                           safety_precautions: str = None, brand_names: str = None):
    conn = get_db_connection()
    conn.execute(
        "UPDATE treatments_clean SET disease_clean_id=?, active_ingredient=?, dosage_rate=?, "
        "application_timing=?, frequency=?, safety_precautions=?, brand_names=? WHERE id=?",
        (disease_clean_id, active_ingredient, dosage_rate,
         application_timing, frequency, safety_precautions, brand_names, treatment_id)
    )
    conn.commit()
    conn.close()

def delete_treatment_clean(treatment_id: int):
    conn = get_db_connection()
    conn.execute("DELETE FROM treatments_clean WHERE id = ?", (treatment_id,))
    conn.commit()
    conn.close()

# ── Refresh token storage ──────────────────────────────────────────────

def store_refresh_token(user_id: int, token: str):
    conn = get_db_connection()
    conn.execute(
        "INSERT OR REPLACE INTO system_settings (key, value) VALUES (?, ?)",
        (f"refresh_token_{user_id}", token)
    )
    conn.commit()
    conn.close()

def get_refresh_token(user_id: int):
    conn = get_db_connection()
    row = conn.execute(
        "SELECT value FROM system_settings WHERE key = ?",
        (f"refresh_token_{user_id}",)
    ).fetchone()
    conn.close()
    return row["value"] if row else None

def remove_refresh_token(user_id: int):
    conn = get_db_connection()
    conn.execute(
        "DELETE FROM system_settings WHERE key = ?",
        (f"refresh_token_{user_id}",)
    )
    conn.commit()
    conn.close()

if __name__ == "__main__":
    init_db()
