from ai_engine import AIEngine
import os

def refresh():
    # Initialize engine - it will load index if exists
    print("Rebuilding FAISS index from current database...")
    engine = AIEngine()
    # Explicitly ingest to overwrite the old index
    engine.ingest_diseases()
    print("Index rebuilt successfully.")

if __name__ == "__main__":
    refresh()
