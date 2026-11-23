"""Sync Artifacts to Mobile Script.

Menyalin file data, model, dan fixture dari backend/ ke folder assets dan test
di mobile/:
1. dataset csv, color_reference.csv -> mobile/assets/data/
2. decision_tree_model.json, knn_model.json, metadata.json,
   perbandingan_model.csv, aturan_decision_tree.txt -> mobile/assets/models/
3. test_vectors.json -> mobile/test/fixtures/

Membuat folder jika belum ada. Tidak mengubah pubspec.yaml.
"""

import os
import shutil

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT_ROOT = os.path.dirname(BASE_DIR)

MOBILE_DIR = os.path.join(PROJECT_ROOT, "mobile")
MOBILE_DATA_DIR = os.path.join(MOBILE_DIR, "assets", "data")
MOBILE_MODELS_DIR = os.path.join(MOBILE_DIR, "assets", "models")
MOBILE_FIXTURES_DIR = os.path.join(MOBILE_DIR, "test", "fixtures")


def sync_to_mobile():
    print("Mempersiapkan folder tujuan di mobile/...")
    os.makedirs(MOBILE_DATA_DIR, exist_ok=True)
    os.makedirs(MOBILE_MODELS_DIR, exist_ok=True)
    os.makedirs(MOBILE_FIXTURES_DIR, exist_ok=True)

    # 1. Salin data
    data_files = [
        ("data/dataset_outfit_labeled.csv", MOBILE_DATA_DIR),
        ("data/color_reference.csv", MOBILE_DATA_DIR),
    ]
    for rel_src, dst_dir in data_files:
        src = os.path.join(BASE_DIR, rel_src)
        if not os.path.exists(src):
            raise FileNotFoundError(f"File sumber tidak ditemukan: {src}")
        shutil.copy2(src, dst_dir)
        print(f"Salin: {rel_src} -> {dst_dir}")

    # 2. Salin models
    model_files = [
        "decision_tree_model.json",
        "knn_model.json",
        "metadata.json",
        "perbandingan_model.csv",
        "aturan_decision_tree.txt",
    ]
    for fn in model_files:
        src = os.path.join(BASE_DIR, "artifacts", fn)
        if not os.path.exists(src):
            raise FileNotFoundError(f"File artefak tidak ditemukan: {src}")
        shutil.copy2(src, MOBILE_MODELS_DIR)
        print(f"Salin: artifacts/{fn} -> {MOBILE_MODELS_DIR}")

    # 3. Salin fixtures
    test_vec_src = os.path.join(BASE_DIR, "artifacts", "test_vectors.json")
    if not os.path.exists(test_vec_src):
        raise FileNotFoundError(f"File test_vectors.json tidak ditemukan: {test_vec_src}")
    shutil.copy2(test_vec_src, MOBILE_FIXTURES_DIR)
    print(f"Salin: artifacts/test_vectors.json -> {MOBILE_FIXTURES_DIR}")

    print("Sinkronisasi ke mobile/ selesai dengan sukses.")


if __name__ == "__main__":
    sync_to_mobile()
