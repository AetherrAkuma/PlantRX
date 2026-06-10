from fastapi import FastAPI, HTTPException, Depends, Header, File, UploadFile, Form, Query
from pydantic import BaseModel
from typing import List, Optional
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import JSONResponse
import os
import shutil
import uuid
import database
from ai_engine import AIEngine
import auth_utils
from datetime import timedelta

app = FastAPI(
    title="PlantRx API",
    description="Strategic Decision-Support System for Crop Disease Diagnosis",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

if not os.path.exists("uploads"):
    os.makedirs("uploads")
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

database.init_db()
ai_engine = AIEngine()

# ── SCHEMAS ─────────────────────────────────────────────────────────

class UserSignup(BaseModel):
    full_name: str
    email: str
    password: str
    farm_location: Optional[str] = None

class UserLogin(BaseModel):
    email: str
    password: str

class Token(BaseModel):
    access_token: str
    token_type: str
    user_id: int
    full_name: str
    role: str
    farm_location: Optional[str] = None
    refresh_token: Optional[str] = None

class ProfileUpdate(BaseModel):
    full_name: str
    farm_location: Optional[str] = None

class ChangePasswordRequest(BaseModel):
    current_password: str
    new_password: str

class SymptomInput(BaseModel):
    crop_id: int
    symptoms_text: str

class Explanation(BaseModel):
    how_it_matched: str
    matched_keywords: List[str]
    raw_similarity_score: float
    confidence_breakdown: str
    alternative_diseases: List[dict]
    key_indicators: List[str]

class DiagnosisResponse(BaseModel):
    disease: str
    description: str
    treatment: Optional[dict] = None
    confidence_score: float
    explanation: Optional[Explanation] = None

class DiseaseCreate(BaseModel):
    crop_id: int
    name: str
    full_description: str

class DiseaseUpdate(BaseModel):
    crop_id: int
    name: str
    full_description: str

class TreatmentCreate(BaseModel):
    disease_clean_id: int
    active_ingredient: str
    dosage_rate: Optional[str] = None
    application_timing: Optional[str] = None
    frequency: Optional[str] = None
    safety_precautions: Optional[str] = None
    brand_names: Optional[str] = None

class TreatmentUpdate(BaseModel):
    disease_clean_id: int
    active_ingredient: str
    dosage_rate: Optional[str] = None
    application_timing: Optional[str] = None
    frequency: Optional[str] = None
    safety_precautions: Optional[str] = None
    brand_names: Optional[str] = None

class ForgotPasswordRequest(BaseModel):
    email: str

class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str

class RefreshTokenRequest(BaseModel):
    user_id: int
    refresh_token: str

# ── AUTH DEPENDENCIES ──────────────────────────────────────────────

async def get_current_user(authorization: str = Header(None)):
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="Missing or invalid token")
    token = authorization.split(" ")[1]
    payload = auth_utils.decode_access_token(token)
    if not payload:
        raise HTTPException(status_code=401, detail="Session expired or invalid")
    return payload

async def admin_only(user: dict = Depends(get_current_user)):
    user_db = database.get_user_by_email(user['sub'])
    if not user_db or user_db['role'] != 'admin':
        raise HTTPException(status_code=403, detail="Admin access required")
    return user_db

# ── MIDDLEWARE ─────────────────────────────────────────────────────

@app.middleware("http")
async def maintenance_check(request, call_next):
    if request.url.path.startswith("/auth") or request.url.path.startswith("/admin"):
        return await call_next(request)
    is_maintenance = database.get_system_setting("maintenance_mode") == "true"
    if is_maintenance:
        return JSONResponse(
            status_code=503,
            content={"detail": "System is currently under maintenance. Please try again later."}
        )
    return await call_next(request)

# ── AUTH ENDPOINTS ─────────────────────────────────────────────────

@app.post("/auth/signup", response_model=Token)
def signup(payload: UserSignup):
    existing_user = database.get_user_by_email(payload.email)
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered.")
    role = "farmer"
    hashed_pw = auth_utils.get_password_hash(payload.password)
    user_id = database.create_user(payload.full_name, payload.email, hashed_pw, payload.farm_location)
    if user_id:
        database.update_user_role(user_id, role)
    refresh_token = auth_utils.create_refresh_token()
    database.store_refresh_token(user_id, refresh_token)
    access_token = auth_utils.create_access_token(
        data={"sub": payload.email, "user_id": user_id, "role": role},
        expires_delta=timedelta(minutes=auth_utils.ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user_id": user_id,
        "full_name": payload.full_name,
        "role": role,
        "farm_location": payload.farm_location,
        "refresh_token": refresh_token,
    }

@app.post("/auth/login", response_model=Token)
def login(payload: UserLogin):
    user = database.get_user_by_email(payload.email)
    if not user or not auth_utils.verify_password(payload.password, user['hashed_password']):
        raise HTTPException(status_code=401, detail="Invalid email or password.")
    refresh_token = auth_utils.create_refresh_token()
    database.store_refresh_token(user['id'], refresh_token)
    access_token = auth_utils.create_access_token(
        data={"sub": user['email'], "user_id": user['id'], "role": user['role']},
        expires_delta=timedelta(minutes=auth_utils.ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user_id": user['id'],
        "full_name": user['full_name'],
        "role": user['role'],
        "farm_location": user['farm_location'],
        "refresh_token": refresh_token,
    }

@app.get("/auth/me")
def get_me(user: dict = Depends(get_current_user)):
    user_db = database.get_user_by_email(user['sub'])
    if not user_db:
        raise HTTPException(status_code=404, detail="User not found")
    return {
        "id": user_db["id"],
        "full_name": user_db["full_name"],
        "email": user_db["email"],
        "role": user_db["role"],
        "farm_location": user_db["farm_location"],
    }

@app.put("/auth/profile")
def update_profile(payload: ProfileUpdate, user: dict = Depends(get_current_user)):
    user_db = database.get_user_by_email(user['sub'])
    if not user_db:
        raise HTTPException(status_code=404, detail="User not found")
    database.update_user_profile(user_db['id'], payload.full_name, payload.farm_location)
    return {"message": "Profile updated successfully"}

@app.post("/auth/change-password")
def change_password(payload: ChangePasswordRequest, user: dict = Depends(get_current_user)):
    user_db = database.get_user_by_email(user['sub'])
    if not user_db:
        raise HTTPException(status_code=404, detail="User not found")
    if not auth_utils.verify_password(payload.current_password, user_db['hashed_password']):
        raise HTTPException(status_code=400, detail="Current password is incorrect")
    new_hashed_pw = auth_utils.get_password_hash(payload.new_password)
    database.update_user_password(user_db['id'], new_hashed_pw)
    return {"message": "Password updated successfully"}

@app.post("/auth/refresh-token")
def refresh_token(payload: RefreshTokenRequest):
    stored = database.get_refresh_token(payload.user_id)
    if not stored or stored != payload.refresh_token:
        raise HTTPException(status_code=401, detail="Invalid refresh token")
    user = database.get_user_by_id(payload.user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    new_refresh_token = auth_utils.create_refresh_token()
    database.store_refresh_token(user['id'], new_refresh_token)
    access_token = auth_utils.create_access_token(
        data={"sub": user['email'], "user_id": user['id'], "role": user['role']},
        expires_delta=timedelta(minutes=auth_utils.ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user_id": user['id'],
        "full_name": user['full_name'],
        "role": user['role'],
        "farm_location": user['farm_location'],
        "refresh_token": new_refresh_token,
    }

@app.post("/auth/forgot-password")
def forgot_password(payload: ForgotPasswordRequest):
    user = database.get_user_by_email(payload.email)
    if not user:
        return {"message": "If the email exists, a reset link has been sent."}
    reset_token = auth_utils.create_reset_token(payload.email)
    database.set_system_setting(f"reset_token_{user['id']}", reset_token)
    return {"message": "Password reset token generated.", "reset_token": reset_token}

@app.post("/auth/reset-password")
def reset_password(payload: ResetPasswordRequest):
    payload_data = auth_utils.decode_reset_token(payload.token)
    if not payload_data or payload_data.get("type") != "password_reset":
        raise HTTPException(status_code=400, detail="Invalid or expired reset token")
    email = payload_data["sub"]
    user = database.get_user_by_email(email)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    stored_token = database.get_system_setting(f"reset_token_{user['id']}")
    if stored_token != payload.token:
        raise HTTPException(status_code=400, detail="Invalid reset token")
    new_hashed_pw = auth_utils.get_password_hash(payload.new_password)
    database.update_user_password(user['id'], new_hashed_pw)
    database.set_system_setting(f"reset_token_{user['id']}", "")
    return {"message": "Password reset successfully"}

@app.post("/auth/logout")
def logout(user: dict = Depends(get_current_user)):
    database.remove_refresh_token(user['user_id'])
    return {"message": "Logged out successfully"}

# ── ADMIN DASHBOARD ────────────────────────────────────────────────

@app.get("/admin/dashboard", dependencies=[Depends(admin_only)])
def admin_dashboard():
    return database.get_dashboard_stats()

@app.get("/admin/users", dependencies=[Depends(admin_only)])
def list_users():
    return database.get_all_users()

@app.get("/admin/users/{user_id}", dependencies=[Depends(admin_only)])
def get_user(user_id: int):
    user = database.get_user_by_id(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user

@app.api_route("/admin/users/{user_id}/role", methods=["GET", "PUT"], dependencies=[Depends(admin_only)])
def update_user_role(user_id: int, new_role: str = Query(..., pattern="^(farmer|admin)$")):
    user = database.get_user_by_id(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    database.update_user_role(user_id, new_role)
    return {"message": f"User {user_id} role updated to {new_role}"}

@app.delete("/admin/users/{user_id}", dependencies=[Depends(admin_only)])
def delete_user(user_id: int):
    user = database.get_user_by_id(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    database.delete_user(user_id)
    return {"message": f"User {user_id} deleted"}

@app.get("/admin/status", dependencies=[Depends(admin_only)])
def system_status():
    stats = database.get_dashboard_stats()
    return {
        "status": "online",
        "maintenance_mode": database.get_system_setting("maintenance_mode") == "true",
        **stats,
    }

@app.api_route("/admin/maintenance", methods=["GET", "POST"], dependencies=[Depends(admin_only)])
def toggle_maintenance(enable: bool):
    database.set_system_setting("maintenance_mode", "true" if enable else "false")
    return {"message": f"Maintenance mode set to {enable}"}

@app.get("/admin/diseases", dependencies=[Depends(admin_only)])
def list_diseases():
    return database.get_all_diseases_clean()

@app.post("/admin/diseases", dependencies=[Depends(admin_only)])
def create_disease(payload: DiseaseCreate):
    new_id = database.add_disease_clean(payload.crop_id, payload.name, payload.full_description)
    return {"id": new_id, "message": "Disease created"}

@app.put("/admin/diseases/{disease_id}", dependencies=[Depends(admin_only)])
def update_disease(disease_id: int, payload: DiseaseUpdate):
    disease = database.get_disease_clean_by_id(disease_id)
    if not disease:
        raise HTTPException(status_code=404, detail="Disease not found")
    database.update_disease_clean(disease_id, payload.crop_id, payload.name, payload.full_description)
    return {"message": "Disease updated"}

@app.delete("/admin/diseases/{disease_id}", dependencies=[Depends(admin_only)])
def delete_disease(disease_id: int):
    disease = database.get_disease_clean_by_id(disease_id)
    if not disease:
        raise HTTPException(status_code=404, detail="Disease not found")
    database.delete_disease_clean(disease_id)
    # Rebuild index after disease delete
    ai_engine.ingest_diseases()
    return {"message": f"Disease {disease_id} and its treatments deleted"}

@app.get("/admin/treatments", dependencies=[Depends(admin_only)])
def list_treatments():
    conn = database.get_db_connection()
    rows = conn.execute("""
        SELECT t.*, d.name as disease_name
        FROM treatments_clean t
        JOIN diseases_clean d ON t.disease_clean_id = d.id
        ORDER BY d.name
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]

@app.post("/admin/treatments", dependencies=[Depends(admin_only)])
def create_treatment(payload: TreatmentCreate):
    new_id = database.add_treatment_clean(
        payload.disease_clean_id, payload.active_ingredient,
        payload.dosage_rate, payload.application_timing,
        payload.frequency, payload.safety_precautions, payload.brand_names
    )
    return {"id": new_id, "message": "Treatment created"}

@app.put("/admin/treatments/{treatment_id}", dependencies=[Depends(admin_only)])
def update_treatment(treatment_id: int, payload: TreatmentUpdate):
    database.update_treatment_clean(
        treatment_id, payload.disease_clean_id, payload.active_ingredient,
        payload.dosage_rate, payload.application_timing,
        payload.frequency, payload.safety_precautions, payload.brand_names
    )
    return {"message": "Treatment updated"}

@app.delete("/admin/treatments/{treatment_id}", dependencies=[Depends(admin_only)])
def delete_treatment(treatment_id: int):
    database.delete_treatment_clean(treatment_id)
    return {"message": f"Treatment {treatment_id} deleted"}

@app.get("/admin/history", dependencies=[Depends(admin_only)])
def get_all_history(limit: int = 50):
    return database.get_recent_history(limit)

@app.post("/admin/rebuild-index", dependencies=[Depends(admin_only)])
def rebuild_index():
    ai_engine.ingest_diseases()
    return {"message": "FAISS index rebuilt"}

@app.get("/admin/flagged-diseases", dependencies=[Depends(admin_only)])
def get_flagged_diseases():
    conn = database.get_db_connection()
    rows = conn.execute("SELECT * FROM flagged_diseases_for_review").fetchall()
    conn.close()
    return [dict(r) for r in rows]

# ── EXPLANATION BUILDER ───────────────────────────────────────────

STOP_WORDS = {
    "the", "a", "an", "is", "are", "was", "were", "be", "been",
    "has", "have", "had", "do", "does", "did", "will", "would",
    "can", "could", "shall", "should", "may", "might", "must",
    "of", "in", "on", "at", "to", "for", "with", "by", "from",
    "as", "and", "or", "but", "if", "then", "else", "when",
    "this", "that", "these", "those", "it", "its", "they", "them",
    "you", "your", "we", "our", "my", "me", "i", "very", "too",
    "so", "just", "about", "not", "no", "nor", "also", "more",
    "some", "any", "all", "both", "each", "few", "most", "other",
    "into", "over", "such", "than", "only", "own", "same", "what",
    "which", "who", "whom", "how", "where", "why",
}

def build_explanation(symptoms_text: str, final_disease: dict,
                       confidence_score: float, confidence_pct: float,
                       search_results: list):
    """Builds an Explanation object describing how the diagnosis was reached."""
    tokens = symptoms_text.lower().split()
    keywords = sorted(set(
        t.strip(".,;:!?()[]{}''\"\"") for t in tokens
        if t.strip(".,;:!?()[]{}''\"\"") not in STOP_WORDS
        and len(t.strip(".,;:!?()[]{}''\"\"")) > 2
    ))

    desc_lower = final_disease.get('full_description', '').lower()
    name_lower = final_disease.get('name', '').lower()
    matched = [kw for kw in keywords if kw in desc_lower or kw in name_lower]

    desc_words = set(desc_lower.split())
    key_indicators = []
    for kw in keywords:
        if kw in desc_lower:
            for phrase in desc_lower.split(". "):
                if kw in phrase and len(phrase) > len(kw) + 5:
                    key_indicators.append(phrase.strip().capitalize())
                    if len(key_indicators) >= 3:
                        break
        if len(key_indicators) >= 3:
            break

    how = f"Your symptoms matched {len(matched)} of {len(keywords)} key terms in the disease profile for '{final_disease['name']}'."
    if len(keywords) == 0:
        how = "Semantic similarity via AI embedding (FAISS) matched your symptom description to this disease profile."

    cb = (
        f"Raw similarity (L2 distance): {confidence_score:.4f} (0.0 = perfect match). "
        f"Converted to confidence: max(0, 100 - ({confidence_score:.4f} × 40)) = {confidence_pct:.1f}%. "
        f"Distances below 0.5 indicate strong similarity."
    )

    alternatives = []
    for res in search_results:
        if database.get_diseases_clean_enabled():
            alt = database.get_disease_clean_by_id(res['disease_id'])
        else:
            alt = database.get_disease_by_id(res['disease_id'])
        if alt and alt['id'] != final_disease['id']:
            alt_conf = max(0, 100 - (res['score'] * 40))
            if alt_conf > 99:
                alt_conf = 99.8
            alternatives.append({
                "name": alt['name'],
                "confidence_score": round(alt_conf, 1),
                "raw_distance": round(res['score'], 4),
            })

    return {
        "how_it_matched": how,
        "matched_keywords": matched[:10],
        "raw_similarity_score": round(confidence_score, 4),
        "confidence_breakdown": cb,
        "alternative_diseases": alternatives[:3],
        "key_indicators": key_indicators[:3],
    }

# ── PUBLIC ENDPOINTS ───────────────────────────────────────────────

@app.get("/")
def read_root():
    return {"message": "PlantRx API is online.", "version": "1.0.0"}

@app.get("/crops")
def get_crops():
    return database.get_crops()

@app.post("/diagnose", response_model=DiagnosisResponse)
def diagnose(payload: SymptomInput):
    search_results = ai_engine.search(payload.symptoms_text, top_k=5)
    if not search_results:
        raise HTTPException(status_code=404, detail="No symptoms matched our database.")
    final_disease = None
    confidence_score = 0.0
    if database.get_diseases_clean_enabled():
        for res in search_results:
            disease = database.get_disease_clean_by_id(res['disease_id'])
            if disease and disease['crop_id'] == payload.crop_id:
                final_disease = disease
                confidence_score = res['score']
                break
        if not final_disease:
            raise HTTPException(status_code=404, detail="Symptoms detected do not match known pathologies for this crop.")
        treatments = database.get_treatment_details_clean(final_disease['id'])
        treatment = treatments[0] if treatments else None
        if treatment:
            treatment['brand_name'] = treatment.pop('brand_names', None)
    else:
        for res in search_results:
            disease = database.get_disease_by_id(res['disease_id'])
            if disease and disease['crop_id'] == payload.crop_id:
                final_disease = disease
                confidence_score = res['score']
                break
        if not final_disease:
            raise HTTPException(status_code=404, detail="Symptoms detected do not match known pathologies for this crop.")
        treatment = database.get_treatment_details(final_disease['id'])
    confidence = max(0, 100 - (confidence_score * 40))
    if confidence > 99:
        confidence = 99.8
    explanation = build_explanation(
        payload.symptoms_text, final_disease,
        confidence_score, confidence, search_results
    )
    return DiagnosisResponse(
        disease=final_disease['name'],
        description=final_disease['full_description'],
        treatment=treatment,
        confidence_score=round(confidence, 1),
        explanation=explanation,
    )

@app.post("/diagnose/v2", response_model=List[DiagnosisResponse])
def diagnose_v2(payload: SymptomInput):
    search_results = ai_engine.search(payload.symptoms_text, top_k=5)
    if not search_results:
        raise HTTPException(status_code=404, detail="No symptoms matched.")
    results = []
    if database.get_diseases_clean_enabled():
        for res in search_results:
            disease = database.get_disease_clean_by_id(res['disease_id'])
            if disease and disease['crop_id'] == payload.crop_id:
                treatments = database.get_treatment_details_clean(disease['id'])
                treatment = treatments[0] if treatments else None
                if treatment:
                    treatment['brand_name'] = treatment.pop('brand_names', None)
                confidence = max(0, 100 - (res['score'] * 40))
                if confidence > 99:
                    confidence = 99.8
                expl = build_explanation(
                    payload.symptoms_text, disease,
                    res['score'], confidence, search_results
                )
                results.append(DiagnosisResponse(
                    disease=disease['name'],
                    description=disease['full_description'],
                    treatment=treatment,
                    confidence_score=round(confidence, 1),
                    explanation=expl,
                ))
    else:
        for res in search_results:
            disease = database.get_disease_by_id(res['disease_id'])
            if disease and disease['crop_id'] == payload.crop_id:
                treatment = database.get_treatment_details(disease['id'])
                confidence = max(0, 100 - (res['score'] * 40))
                if confidence > 99:
                    confidence = 99.8
                expl = build_explanation(
                    payload.symptoms_text, disease,
                    res['score'], confidence, search_results
                )
                results.append(DiagnosisResponse(
                    disease=disease['name'],
                    description=disease['full_description'],
                    treatment=treatment,
                    confidence_score=round(confidence, 1),
                    explanation=expl,
                ))
    if not results:
        raise HTTPException(status_code=404, detail="No matching diseases for this crop.")
    return results

@app.post("/history")
async def log_history(
    user_id: int = Form(...),
    crop_id: int = Form(...),
    treatment_id: int = Form(...),
    amount_used: Optional[str] = Form(None),
    notes: Optional[str] = Form(None),
    image: Optional[UploadFile] = File(None)
):
    image_path = None
    if image:
        file_ext = image.filename.split(".")[-1]
        file_name = f"{uuid.uuid4()}.{file_ext}"
        image_path = f"uploads/{file_name}"
        with open(image_path, "wb") as buffer:
            shutil.copyfileobj(image.file, buffer)
    conn = database.get_db_connection()
    try:
        conn.execute(
            "INSERT INTO user_farm_lot_histories (user_id, crop_id, treatment_id, amount_used, notes, image_path) VALUES (?, ?, ?, ?, ?, ?)",
            (user_id, crop_id, treatment_id, amount_used, notes, image_path)
        )
        conn.commit()
        return {"status": "success", "message": "Application logged to ledger."}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        conn.close()

@app.get("/history/{user_id}")
def get_user_history(user_id: int):
    conn = database.get_db_connection()
    query = """
    SELECT
        h.*,
        c.name as crop_name,
        COALESCE(d.name, dc.name) as disease_name,
        COALESCE(d.full_description, dc.full_description) as disease_description,
        COALESCE(t.active_ingredient, tc.active_ingredient) as active_ingredient,
        COALESCE(t.dosage_rate, tc.dosage_rate) as dosage_rate,
        COALESCE(t.application_timing, tc.application_timing) as application_timing,
        COALESCE(t.frequency, tc.frequency) as frequency,
        COALESCE(t.safety_precautions, tc.safety_precautions) as safety_precautions,
        COALESCE(p.brand_name, tc.brand_names) as brand_name
    FROM user_farm_lot_histories h
    JOIN crops c ON h.crop_id = c.id
    LEFT JOIN treatments t ON h.treatment_id = t.id
    LEFT JOIN diseases d ON t.disease_id = d.id
    LEFT JOIN commercial_products p ON p.treatment_id = t.id
    LEFT JOIN treatments_clean tc ON h.treatment_id = tc.id
    LEFT JOIN diseases_clean dc ON tc.disease_clean_id = dc.id
    WHERE h.user_id = ?
    ORDER BY h.applied_at DESC
    """
    history = conn.execute(query, (user_id,)).fetchall()
    conn.close()
    return [dict(row) for row in history]

@app.get("/diseases")
def list_diseases():
    return database.get_all_diseases()

@app.get("/diseases/{disease_id}/treatments")
def list_treatments(disease_id: int):
    if database.get_diseases_clean_enabled():
        return database.get_treatment_details_clean(disease_id)
    return database.get_treatment_details(disease_id)

@app.put("/history/{history_id}")
async def update_history_entry(
    history_id: int,
    amount_used: Optional[str] = Form(None),
    notes: Optional[str] = Form(None),
    image: Optional[UploadFile] = File(None)
):
    image_path = None
    if image:
        file_ext = image.filename.split(".")[-1]
        file_name = f"{uuid.uuid4()}.{file_ext}"
        image_path = f"uploads/{file_name}"
        with open(image_path, "wb") as buffer:
            shutil.copyfileobj(image.file, buffer)
    conn = database.get_db_connection()
    try:
        existing = conn.execute("SELECT image_path FROM user_farm_lot_histories WHERE id = ?", (history_id,)).fetchone()
        if not existing:
            raise HTTPException(status_code=404, detail="History entry not found")
        old_image = existing["image_path"]
        updates = []
        params = []
        if amount_used is not None:
            updates.append("amount_used = ?")
            params.append(amount_used)
        if notes is not None:
            updates.append("notes = ?")
            params.append(notes)
        if image_path is not None:
            updates.append("image_path = ?")
            params.append(image_path)
            if old_image and os.path.exists(old_image):
                os.remove(old_image)
        if updates:
            params.append(history_id)
            conn.execute(f"UPDATE user_farm_lot_histories SET {', '.join(updates)} WHERE id = ?", params)
            conn.commit()
        return {"status": "success", "message": "History entry updated."}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        conn.close()

@app.delete("/history/{history_id}")
def delete_history_entry(history_id: int):
    conn = database.get_db_connection()
    try:
        entry = conn.execute("SELECT image_path FROM user_farm_lot_histories WHERE id = ?", (history_id,)).fetchone()
        if not entry:
            raise HTTPException(status_code=404, detail="History entry not found")
        if entry["image_path"] and os.path.exists(entry["image_path"]):
            os.remove(entry["image_path"])
        conn.execute("DELETE FROM user_farm_lot_histories WHERE id = ?", (history_id,))
        conn.commit()
        return {"status": "success", "message": "History entry deleted."}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        conn.close()

if __name__ == "__main__":
    import uvicorn
    import os
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)
