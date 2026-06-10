"""
PlantRX Disease & Treatment Deduplication Pipeline
Uses embedding clustering + fuzzy matching to clean the database.

Steps:
  1. Load diseases, treatments from SQLite
  2. Pre-filter garbage entries (dosage-as-disease, application methods)
  3. Vectorize descriptions with SentenceTransformer
  4. Agglomerative clustering (cosine distance, threshold 0.85)
  5. Merge clusters → canonical entries
  6. Merge treatments (union for merged diseases)
  7. Write diseases_clean, treatments_clean tables
  8. Rebuild FAISS index
"""

import re
import sqlite3
import numpy as np
from collections import Counter
from rapidfuzz import fuzz
from sentence_transformers import SentenceTransformer
from sklearn.cluster import AgglomerativeClustering
import faiss
import database

DB_PATH = "plantrx.db"
MODEL_NAME = "all-MiniLM-L6-v2"

# ── Pattern detection ──────────────────────────────────────────────────

DOSAGE_PATTERN = re.compile(
    r"^(\d+(?:\.\d+)?[\s\-]*)?"
    r"(mL|L|tbsp|Tbsp|g|kg|mL/ha|g/ha|prod\.|kg prod|L prod|water|ha)",
    re.IGNORECASE,
)

APPLICATION_PATTERN = re.compile(
    r"(drone|knapsack|foliar|seed treatment|foliar spray|"
    r"spray application|pheromone|lure|PIP|plant.incorporated)",
    re.IGNORECASE,
)

GENERIC_PATTERN = re.compile(
    r"^(general damage|competing plants|weeds?|treatment|"
    r"field rats|grasses|sedge|broadleaf|broadleaves)$",
    re.IGNORECASE,
)


def is_dosage_entry(name: str) -> bool:
    return bool(DOSAGE_PATTERN.match(name.strip()))


def is_application_method(name: str) -> bool:
    return bool(APPLICATION_PATTERN.search(name))


def is_generic_garbage(name: str) -> bool:
    return bool(GENERIC_PATTERN.match(name.strip()))


def is_valid_disease(name: str) -> bool:
    name_s = name.strip()
    if len(name_s) < 3:
        return False
    if is_dosage_entry(name_s):
        return False
    if is_generic_garbage(name_s):
        return False
    return True


# ── Data loading ───────────────────────────────────────────────────────

def load_data():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row

    diseases = [dict(r) for r in conn.execute(
        "SELECT id, crop_id, name, full_description FROM diseases"
    ).fetchall()]

    treatments = [dict(r) for r in conn.execute(
        "SELECT id, disease_id, active_ingredient, dosage_rate, "
        "application_timing, frequency, safety_precautions FROM treatments"
    ).fetchall()]

    products = [dict(r) for r in conn.execute(
        "SELECT id, treatment_id, brand_name FROM commercial_products"
    ).fetchall()]

    conn.close()
    return diseases, treatments, products


# ── Pre-filtering ──────────────────────────────────────────────────────

def prefilter(diseases):
    valid = []
    flagged = []
    for d in diseases:
        if is_valid_disease(d["name"]):
            valid.append(d)
        else:
            flagged.append(d)
    return valid, flagged


# ── Clustering ──────────────────────────────────────────────────────────

def cluster_diseases(diseases, threshold=0.85):
    model = SentenceTransformer(MODEL_NAME)
    descriptions = [d["full_description"] for d in diseases]
    names = [d["name"] for d in diseases]

    print(f"Vectorizing {len(descriptions)} diseases ...")
    vectors = model.encode(descriptions, show_progress_bar=True)
    vectors = np.array(vectors).astype("float32")

    print("Clustering ...")
    clustering = AgglomerativeClustering(
        n_clusters=None,
        distance_threshold=1.0 - threshold,
        metric="cosine",
        linkage="average",
    )
    labels = clustering.fit_predict(vectors)

    clusters = {}
    for idx, label in enumerate(labels):
        clusters.setdefault(int(label), []).append(idx)

    print(f"Found {len(clusters)} clusters (from {len(diseases)} entries)")
    return clusters, labels, vectors


# ── Merge strategies ───────────────────────────────────────────────────

def pick_canonical_name(entries):
    names = [e["name"].strip() for e in entries]
    counter = Counter(names)
    most_common = counter.most_common(1)[0][0]
    return most_common


def pick_canonical_description(entries):
    best = ""
    for e in entries:
        desc = (e.get("full_description") or "").strip()
        if len(desc) > len(best):
            best = desc
    return best


def pick_crop_id(entries):
    crops = [e["crop_id"] for e in entries]
    return Counter(crops).most_common(1)[0][0]


def merge_cluster(entries, cluster_id):
    canonical = {
        "id": cluster_id,
        "crop_id": pick_crop_id(entries),
        "name": pick_canonical_name(entries),
        "full_description": pick_canonical_description(entries),
        "source_ids": [e["id"] for e in entries],
    }
    return canonical


# ── Treatment merging ──────────────────────────────────────────────────

def merge_treatments_for_disease(source_ids, all_treatments, all_products):
    related = [t for t in all_treatments if t["disease_id"] in source_ids]
    seen_ingredients = set()
    merged = []
    for t in related:
        key = t["active_ingredient"].strip().upper()
        if key not in seen_ingredients:
            seen_ingredients.add(key)
            t_dict = dict(t)
            t_dict["id"] = len(merged) + 1
            products = [p for p in all_products if p["treatment_id"] == t["id"]]
            t_dict["brand_names"] = [p["brand_name"] for p in products]
            t_dict.pop("disease_id", None)
            merged.append(t_dict)
    return merged


# ── Database migration ─────────────────────────────────────────────────

def create_clean_tables(conn, clean_diseases, all_treatments, all_products,
                        flagged_diseases):
    cur = conn.cursor()

    cur.execute("DROP TABLE IF EXISTS diseases_clean")
    cur.execute("DROP TABLE IF EXISTS treatments_clean")
    cur.execute("DROP TABLE IF EXISTS commercial_products_clean")
    cur.execute("DROP TABLE IF EXISTS flagged_diseases_for_review")

    cur.execute("""
        CREATE TABLE diseases_clean (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            crop_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            full_description TEXT NOT NULL,
            source_ids TEXT,
            FOREIGN KEY (crop_id) REFERENCES crops(id)
        )
    """)

    cur.execute("""
        CREATE TABLE treatments_clean (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            disease_clean_id INTEGER NOT NULL,
            active_ingredient TEXT NOT NULL,
            dosage_rate TEXT,
            application_timing TEXT,
            frequency TEXT,
            safety_precautions TEXT,
            brand_names TEXT,
            FOREIGN KEY (disease_clean_id) REFERENCES diseases_clean(id)
        )
    """)

    cur.execute("""
        CREATE TABLE flagged_diseases_for_review (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            original_id INTEGER,
            name TEXT,
            full_description TEXT,
            crop_id INTEGER,
            flag_reason TEXT
        )
    """)

    for d in clean_diseases:
        cur.execute(
            "INSERT INTO diseases_clean (crop_id, name, full_description, source_ids) "
            "VALUES (?, ?, ?, ?)",
            (d["crop_id"], d["name"], d["full_description"],
             ",".join(str(s) for s in d["source_ids"])),
        )
        clean_id = cur.lastrowid

        treatments = merge_treatments_for_disease(
            d["source_ids"], all_treatments, all_products
        )
        for t in treatments:
            cur.execute(
                "INSERT INTO treatments_clean "
                "(disease_clean_id, active_ingredient, dosage_rate, "
                "application_timing, frequency, safety_precautions, brand_names) "
                "VALUES (?, ?, ?, ?, ?, ?, ?)",
                (clean_id, t["active_ingredient"], t["dosage_rate"],
                 t["application_timing"], t["frequency"], t["safety_precautions"],
                 ", ".join(t["brand_names"])),
            )

    for d in flagged_diseases:
        reason = []
        if is_dosage_entry(d["name"]):
            reason.append("dosage_as_disease")
        if is_application_method(d["name"]):
            reason.append("application_method")
        if is_generic_garbage(d["name"]):
            reason.append("generic_garbage")
        cur.execute(
            "INSERT INTO flagged_diseases_for_review "
            "(original_id, name, full_description, crop_id, flag_reason) "
            "VALUES (?, ?, ?, ?, ?)",
            (d["id"], d["name"], d["full_description"], d["crop_id"],
             ", ".join(reason)),
        )

    conn.commit()
    print(f"Inserted {len(clean_diseases)} clean diseases, "
          f"{len(flagged_diseases)} flagged for review")


# ── FAISS rebuild ──────────────────────────────────────────────────────

def rebuild_faiss(conn):
    cur = conn.cursor()
    cur.execute("SELECT id, name, full_description FROM diseases_clean")
    diseases = [dict(r) for r in cur.fetchall()]

    model = SentenceTransformer(MODEL_NAME)
    descriptions = [d["full_description"] for d in diseases]
    ids = [d["id"] for d in diseases]

    print(f"Vectorizing {len(descriptions)} clean diseases for FAISS ...")
    vectors = model.encode(descriptions, show_progress_bar=True)
    vectors = np.array(vectors).astype("float32")

    dimension = vectors.shape[1]
    index = faiss.IndexFlatL2(dimension)
    index.add(vectors)

    faiss.write_index(index, "symptoms.index")
    np.save("disease_mapping.npy", np.array(ids))
    print(f"FAISS index rebuilt: {len(ids)} vectors")


# ── Report ─────────────────────────────────────────────────────────────

def generate_report(clean_diseases, flagged_diseases, original_count):
    print(f"\n{'='*60}")
    print(f"DEDUPLICATION REPORT")
    print(f"{'='*60}")
    print(f"Original disease entries: {original_count}")
    print(f"Clean disease entries:    {len(clean_diseases)}")
    print(f"Flagged for review:       {len(flagged_diseases)}")
    print(f"Reduction:                "
          f"{100 - (len(clean_diseases) / original_count * 100):.1f}%")
    print(f"{'='*60}")

    if flagged_diseases:
        print(f"\nFlagged entries (first 20):")
        for d in flagged_diseases[:20]:
            print(f"  [ID {d['id']}] {d['name'][:60]}")

    print(f"\nSample clusters:")
    from collections import defaultdict
    type_count = defaultdict(int)
    for d in clean_diseases:
        if len(d["source_ids"]) > 1:
            type_count["merged"] += 1
        else:
            type_count["single"] += 1
    print(f"  Merged clusters:  {type_count['merged']}")
    print(f"  Unchanged entries: {type_count['single']}")


# ── Main pipeline ──────────────────────────────────────────────────────

def deduplicate(threshold=0.85):
    print("=" * 60)
    print("  PlantRX Deduplication Pipeline")
    print("=" * 60)

    diseases, treatments, products = load_data()
    original_count = len(diseases)
    print(f"\nLoaded {original_count} diseases, "
          f"{len(treatments)} treatments, {len(products)} products")

    valid, flagged = prefilter(diseases)
    print(f"After pre-filter: {len(valid)} valid, {len(flagged)} flagged")

    if len(valid) < 2:
        print("Too few valid diseases to cluster. Skipping.")
        return

    clusters, labels, vectors = cluster_diseases(valid, threshold)

    clean_diseases = []
    cluster_list = sorted(clusters.items(), key=lambda x: x[0])
    for cluster_id, indices in cluster_list:
        entries = [valid[i] for i in indices]
        canonical = merge_cluster(entries, cluster_id)
        canonical["id"] = cluster_id + 1
        clean_diseases.append(canonical)

    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    create_clean_tables(conn, clean_diseases, treatments, products, flagged)

    rebuild_faiss(conn)
    conn.close()

    # Write review file
    with open("flagged_for_review.csv", "w", encoding="utf-8") as f:
        f.write("original_id,name,flag_reason\n")
        for d in flagged:
            reason = []
            if is_dosage_entry(d["name"]):
                reason.append("dosage")
            if is_application_method(d["name"]):
                reason.append("application")
            if is_generic_garbage(d["name"]):
                reason.append("generic")
            f.write(f'{d["id"]},"{d["name"]}","{", ".join(reason)}"\n')
    print(f"\nFlagged entries written to flagged_for_review.csv")

    generate_report(clean_diseases, flagged, original_count)
    print("\nDeduplication complete. Run the server to use the cleaned data.")

    return clean_diseases


if __name__ == "__main__":
    import sys
    threshold = float(sys.argv[1]) if len(sys.argv) > 1 else 0.85
    deduplicate(threshold=threshold)
