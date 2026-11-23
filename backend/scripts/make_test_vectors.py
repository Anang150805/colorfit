"""Make Test Vectors Script.

Membuat artifacts/test_vectors.json berisi 60 kasus uji:
- 40 baris pertama diambil dari dataset_outfit_labeled.csv.
- 20 kasus berikutnya adalah warna RGB sintetis acak dengan seed tetap (42),
  undertone bergantian (warm, cool, neutral).

Tiap kasus memuat:
- undertone, rgb [r, g, b], hsv [h, s, v]
- features: 10 fitur sesuai urutan standar
- dt: {label, path: [{feature, threshold, value, goes: "left" | "right"}]}
- knn: {label, score0, score1, neighbors: [{index, distance}] (5 terdekat)}

Verifikasi silang:
Memastikan prediksi KNN implementasi JSON persis sama dengan scikit-learn
KNeighborsClassifier(n_neighbors=5, weights="distance") yang dilatih pada
vektor dan label latihan.
"""

import os
import json
import math
import random
import colorsys
import numpy as np
import pandas as pd
from sklearn.neighbors import KNeighborsClassifier

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE_DIR, "data", "dataset_outfit_labeled.csv")
ARTIFACTS_DIR = os.path.join(BASE_DIR, "artifacts")
OUTPUT_PATH = os.path.join(ARTIFACTS_DIR, "test_vectors.json")


def extract_features_vector(undertone: str, r: float, g: float, b: float, hue: float, sat: float, val: float) -> list[float]:
    u = undertone.strip().lower()
    u_cool = 1.0 if u == "cool" else 0.0
    u_neutral = 1.0 if u == "neutral" else 0.0
    u_warm = 1.0 if u == "warm" else 0.0

    hue_rad = math.radians(hue)
    h_sin = math.sin(hue_rad)
    h_cos = math.cos(hue_rad)

    return [u_cool, u_neutral, u_warm, float(r), float(g), float(b), h_sin, h_cos, float(sat), float(val)]


def trace_decision_tree(node: dict, feat_dict: dict, path: list[dict]) -> int:
    if node["type"] == "leaf":
        return int(node["prediction"])

    f_name = node["feature"]
    thresh = float(node["threshold"])
    val = float(feat_dict[f_name])

    if val <= thresh:
        path.append({
            "feature": f_name,
            "threshold": thresh,
            "value": round(val, 4),
            "goes": "left",
        })
        return trace_decision_tree(node["left"], feat_dict, path)
    else:
        path.append({
            "feature": f_name,
            "threshold": thresh,
            "value": round(val, 4),
            "goes": "right",
        })
        return trace_decision_tree(node["right"], feat_dict, path)


def make_test_vectors():
    print("Membaca model dari artifacts...")
    with open(os.path.join(ARTIFACTS_DIR, "decision_tree_model.json"), "r", encoding="utf-8") as f:
        dt_data = json.load(f)

    with open(os.path.join(ARTIFACTS_DIR, "knn_model.json"), "r", encoding="utf-8") as f:
        knn_data = json.load(f)

    features_list = dt_data["features"]

    mean = np.array(knn_data["scaler"]["mean"], dtype=np.float64)
    scale = np.array(knn_data["scaler"]["scale"], dtype=np.float64)
    train_scaled = np.array(knn_data["training_vectors"], dtype=np.float64)
    train_labels = np.array(knn_data["training_labels"], dtype=np.int64)

    # Inisialisasi scikit-learn KNN untuk cross-check
    sklearn_knn = KNeighborsClassifier(n_neighbors=5, weights="distance")
    sklearn_knn.fit(train_scaled, train_labels)

    # 1. Ambil 40 kasus dari dataset
    df = pd.read_csv(DATASET_PATH)
    cases_raw = []
    # Ambil sampel bervariasi dengan seed tetap
    sample_df = df.sample(n=40, random_state=42).reset_index(drop=True)
    for _, row in sample_df.iterrows():
        cases_raw.append({
            "undertone": str(row["undertone"]),
            "rgb": [int(row["red"]), int(row["green"]), int(row["blue"])],
            "hsv": [round(float(row["hue"]), 2), round(float(row["saturation"]), 2), round(float(row["value"]), 2)],
        })

    # 2. Tambah 20 warna acak dengan seed tetap
    rng = random.Random(42)
    undertones_cycle = ["warm", "cool", "neutral"]
    for i in range(20):
        u = undertones_cycle[i % 3]
        r = rng.randint(0, 255)
        g = rng.randint(0, 255)
        b = rng.randint(0, 255)

        h_norm, s_norm, v_norm = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        hue_deg = h_norm * 360.0
        sat_pct = s_norm * 100.0
        val_pct = v_norm * 100.0

        cases_raw.append({
            "undertone": u,
            "rgb": [r, g, b],
            "hsv": [round(hue_deg, 2), round(sat_pct, 2), round(val_pct, 2)],
        })

    assert len(cases_raw) == 60, f"Total kasus harus 60, didapat {len(cases_raw)}"

    # 3. Proses setiap kasus dan bandingkan
    test_vectors = []
    for case_idx, c in enumerate(cases_raw):
        u = c["undertone"]
        r, g, b = c["rgb"]
        hue, sat, val = c["hsv"]

        feats = extract_features_vector(u, r, g, b, hue, sat, val)
        f_dict = dict(zip(features_list, feats))

        # Decision Tree tracing
        dt_path = []
        dt_label = trace_decision_tree(dt_data["root"], f_dict, dt_path)

        # KNN calculation
        x_vec = np.array(feats, dtype=np.float64)
        x_scaled = (x_vec - mean) / scale

        dists = np.sqrt(np.sum((train_scaled - x_scaled) ** 2, axis=1))
        k_indices = np.argsort(dists)[:5]
        k_dists = dists[k_indices]
        k_labels = train_labels[k_indices]

        neighbors_info = []
        for rank in range(5):
            idx = int(k_indices[rank])
            dist_val = float(k_dists[rank])
            neighbors_info.append({
                "index": idx,
                "distance": round(dist_val, 6),
            })

        # Hitung skor bobot KNN
        if np.any(k_dists == 0.0):
            zero_mask = (k_dists == 0.0)
            zero_labels = k_labels[zero_mask]
            vals, counts = np.unique(zero_labels, return_counts=True)
            knn_label = int(vals[np.argmax(counts)])
            score0 = 1.0 if knn_label == 0 else 0.0
            score1 = 1.0 if knn_label == 1 else 0.0
        else:
            weights = 1.0 / k_dists
            w0 = float(np.sum(weights[k_labels == 0]))
            w1 = float(np.sum(weights[k_labels == 1]))
            total_w = w0 + w1
            score0 = round(w0 / total_w, 6) if total_w > 0 else 0.0
            score1 = round(w1 / total_w, 6) if total_w > 0 else 0.0
            knn_label = 1 if w1 > w0 else 0

        # Verifikasi silang dengan scikit-learn
        sk_pred = int(sklearn_knn.predict([x_scaled])[0])
        assert knn_label == sk_pred, (
            f"Ketidakcocokan prediksi KNN pada kasus #{case_idx}: mandiri={knn_label} vs sklearn={sk_pred}"
        )

        test_vectors.append({
            "undertone": u,
            "rgb": [r, g, b],
            "hsv": [hue, sat, val],
            "features": [round(x, 6) for x in feats],
            "dt": {
                "label": dt_label,
                "path": dt_path,
            },
            "knn": {
                "label": knn_label,
                "score0": score0,
                "score1": score1,
                "neighbors": neighbors_info,
            },
        })

    with open(OUTPUT_PATH, "w", encoding="utf-8") as f:
        json.dump(test_vectors, f, indent=2)

    print(f"Berhasil membuat 60 kasus uji test_vectors.json -> {OUTPUT_PATH}")


if __name__ == "__main__":
    make_test_vectors()
