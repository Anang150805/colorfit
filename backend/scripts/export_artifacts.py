"""Export Artifacts Script.

Tugas:
1. Decision Tree: Salin reference_model/decision_tree_model.json apa adanya ke artifacts/.
2. KNN: Baca reference_model/knn_model.json, unscale vektor latihan, cocokkan
   dengan fitur setiap baris dataset_outfit_labeled.csv (toleransi 1e-3),
   tambahkan field 'training_meta' sejajar indeksnya: [{color, hex, undertone, label}].
   Wajib 189/189 cocok dan label identik.
3. Urutan fitur WAJIB konsisten:
   ['undertone_cool', 'undertone_neutral', 'undertone_warm', 'red', 'green', 'blue',
    'hue_sin', 'hue_cos', 'saturation', 'value']
4. Salin file pendukung: metadata.json, perbandingan_model.csv, aturan_decision_tree.txt.
"""

import os
import json
import math
import shutil
import pandas as pd
import numpy as np

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE_DIR, "data", "dataset_outfit_labeled.csv")
REF_DIR = os.path.join(BASE_DIR, "reference_model")
ARTIFACTS_DIR = os.path.join(BASE_DIR, "artifacts")

EXPECTED_FEATURES = [
    "undertone_cool",
    "undertone_neutral",
    "undertone_warm",
    "red",
    "green",
    "blue",
    "hue_sin",
    "hue_cos",
    "saturation",
    "value",
]


def extract_features_from_row(row: pd.Series) -> list[float]:
    """Ekstrak 10 fitur sesuai urutan standar."""
    u = str(row["undertone"]).strip().lower()
    u_cool = 1.0 if u == "cool" else 0.0
    u_neutral = 1.0 if u == "neutral" else 0.0
    u_warm = 1.0 if u == "warm" else 0.0

    r = float(row["red"])
    g = float(row["green"])
    b = float(row["blue"])

    hue_deg = float(row["hue"])
    hue_rad = math.radians(hue_deg)
    h_sin = math.sin(hue_rad)
    h_cos = math.cos(hue_rad)

    sat = float(row["saturation"])
    val = float(row["value"])

    return [u_cool, u_neutral, u_warm, r, g, b, h_sin, h_cos, sat, val]


def export_artifacts():
    os.makedirs(ARTIFACTS_DIR, exist_ok=True)
    print(f"Mulai export artefak dari: {REF_DIR} -> {ARTIFACTS_DIR}")

    # 1. Salin Decision Tree apa adanya
    src_dt = os.path.join(REF_DIR, "decision_tree_model.json")
    dst_dt = os.path.join(ARTIFACTS_DIR, "decision_tree_model.json")
    with open(src_dt, "r", encoding="utf-8") as f:
        dt_data = json.load(f)

    # Validasi struktur DT
    assert dt_data.get("features") == EXPECTED_FEATURES, f"Urutan fitur DT tidak sesuai: {dt_data.get('features')}"
    assert "root" in dt_data, "Format DT tidak memiliki root"
    shutil.copy2(src_dt, dst_dt)
    print("Decision Tree berhasil disalin.")

    # 2. Rekonstruksi metadata KNN
    src_knn = os.path.join(REF_DIR, "knn_model.json")
    dst_knn = os.path.join(ARTIFACTS_DIR, "knn_model.json")
    with open(src_knn, "r", encoding="utf-8") as f:
        knn_data = json.load(f)

    assert knn_data.get("features") == EXPECTED_FEATURES, f"Urutan fitur KNN tidak sesuai: {knn_data.get('features')}"
    mean = np.array(knn_data["scaler"]["mean"], dtype=np.float64)
    scale = np.array(knn_data["scaler"]["scale"], dtype=np.float64)
    training_vectors = np.array(knn_data["training_vectors"], dtype=np.float64)
    training_labels = knn_data["training_labels"]

    # Unscale training vectors
    unscaled_vectors = training_vectors * scale + mean

    # Muat dataset untuk pencocokan
    df = pd.read_csv(DATASET_PATH)
    df_features = np.array([extract_features_from_row(r) for _, r in df.iterrows()], dtype=np.float64)

    training_meta = []
    matched_dataset_indices = []

    for i, u_vec in enumerate(unscaled_vectors):
        diffs = np.max(np.abs(df_features - u_vec), axis=1)
        matching_indices = np.where(diffs < 1e-3)[0]

        if len(matching_indices) == 0:
            raise ValueError(f"Vektor latih ke-{i} tidak cocok dengan baris mana pun di dataset!")

        target_label = int(training_labels[i])
        # Pilih baris yang memiliki label_final sama persis
        selected_idx = None
        for idx in matching_indices:
            row_label = int(df.iloc[idx]["label_final"])
            if row_label == target_label and idx not in matched_dataset_indices:
                selected_idx = idx
                break

        # Fallback jika duplicate feature sudah masuk
        if selected_idx is None:
            for idx in matching_indices:
                if int(df.iloc[idx]["label_final"]) == target_label:
                    selected_idx = idx
                    break

        if selected_idx is None:
            raise ValueError(f"Vektor latih ke-{i} (label={target_label}) tidak menemukan baris dengan label identik!")

        matched_dataset_indices.append(selected_idx)
        row = df.iloc[selected_idx]
        training_meta.append({
            "color": str(row["color"]),
            "hex": str(row["hex_code"]),
            "undertone": str(row["undertone"]),
            "label": int(row["label_final"]),
        })

    assert len(training_meta) == 189, f"Diharapkan 189 training_meta, didapat {len(training_meta)}"
    for i, meta in enumerate(training_meta):
        assert meta["label"] == int(training_labels[i]), f"Label tidak cocok pada indeks {i}: {meta['label']} vs {training_labels[i]}"

    knn_data["training_meta"] = training_meta
    with open(dst_knn, "w", encoding="utf-8") as f:
        json.dump(knn_data, f, indent=2)
    print(f"KNN model berhasil diperbarui dengan training_meta (189/189 cocok sempurna) -> {dst_knn}")

    # 3. Salin file pendukung
    files_to_copy = [
        "metadata.json",
        "perbandingan_model.csv",
        "aturan_decision_tree.txt",
    ]
    for fn in files_to_copy:
        src = os.path.join(REF_DIR, fn)
        dst = os.path.join(ARTIFACTS_DIR, fn)
        shutil.copy2(src, dst)
        print(f"Salin: {fn} -> artifacts/{fn}")

    print("Semua artefak berhasil diekspor.")


if __name__ == "__main__":
    export_artifacts()
