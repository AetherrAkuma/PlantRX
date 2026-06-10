import faiss
import numpy as np
from sentence_transformers import SentenceTransformer
import os
import database

MODEL_NAME = 'all-MiniLM-L6-v2'
INDEX_PATH = 'symptoms.index'
# mapping of index position to disease_id
MAPPING_PATH = 'disease_mapping.npy'

class AIEngine:
    def __init__(self):
        print(f"Initializing AI Engine with model: {MODEL_NAME}")
        self.model = SentenceTransformer(MODEL_NAME)
        self.index = None
        self.disease_ids = []
        self.load_index()

    def load_index(self):
        if os.path.exists(INDEX_PATH) and os.path.exists(MAPPING_PATH):
            self.index = faiss.read_index(INDEX_PATH)
            self.disease_ids = np.load(MAPPING_PATH).tolist()
            print("FAISS index loaded.")
        else:
            print("FAISS index not found. Ingestion required.")

    def ingest_diseases(self):
        """Reads all diseases from SQL and builds the FAISS index."""
        if database.get_diseases_clean_enabled():
            diseases = database.get_all_diseases_clean()
        else:
            diseases = database.get_all_diseases()
        if not diseases:
            print("No diseases found in database to ingest.")
            return

        descriptions = [d['full_description'] for d in diseases]
        self.disease_ids = [d['id'] for d in diseases]

        print(f"Vectorizing {len(descriptions)} diseases...")
        vectors = self.model.encode(descriptions)
        
        # Convert to float32 for FAISS
        vectors = np.array(vectors).astype('float32')

        # Build index
        dimension = vectors.shape[1]
        self.index = faiss.IndexFlatL2(dimension)
        self.index.add(vectors)

        # Save index and mapping
        faiss.write_index(self.index, INDEX_PATH)
        np.save(MAPPING_PATH, np.array(self.disease_ids))
        print("FAISS index built and saved.")

    def search(self, query: str, top_k: int = 1):
        if self.index is None:
            return []

        query_vector = self.model.encode([query]).astype('float32')
        distances, indices = self.index.search(query_vector, top_k)

        results = []
        for i in range(len(indices[0])):
            idx = indices[0][i]
            if idx != -1:
                results.append({
                    "disease_id": self.disease_ids[idx],
                    "score": float(distances[0][i])
                })
        return results

if __name__ == "__main__":
    engine = AIEngine()
    engine.ingest_diseases()
