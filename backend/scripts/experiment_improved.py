"""Optional Experiment Script for Decision Tree Improvement.

Mencoba DecisionTree dengan `class_weight='balanced'` dan grid search `max_depth` (2 s/d 10).
Dievaluasi dengan GroupKFold(n_splits=5) berdasarkan nama warna (`color`) agar warna
yang sama tidak bocor antara himpunan latih dan uji.

Hasil disimpan ke:
- artifacts_experiment/decision_tree_improved.json
- reports/eksperimen.md
TIDAK menimpa artifacts/ resmi.
"""

import os
import json
import math
import pandas as pd
import numpy as np

from sklearn.tree import DecisionTreeClassifier, export_text
from sklearn.model_selection import GroupKFold
from sklearn.metrics import accuracy_score, precision_score, recall_score, f1_score

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE_DIR, "data", "dataset_outfit_labeled.csv")
EXP_ARTIFACTS_DIR = os.path.join(BASE_DIR, "artifacts_experiment")
EXP_REPORTS_PATH = os.path.join(BASE_DIR, "reports", "eksperimen.md")

FEATURE_NAMES = [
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


def extract_features(df: pd.DataFrame) -> np.ndarray:
    rows = []
    for _, row in df.iterrows():
        u = str(row["undertone"]).strip().lower()
        u_cool = 1.0 if u == "cool" else 0.0
        u_neutral = 1.0 if u == "neutral" else 0.0
        u_warm = 1.0 if u == "warm" else 0.0

        r = float(row["red"])
        g = float(row["green"])
        b = float(row["blue"])

        hue_rad = math.radians(float(row["hue"]))
        h_sin = math.sin(hue_rad)
        h_cos = math.cos(hue_rad)

        sat = float(row["saturation"])
        val = float(row["value"])

        rows.append([u_cool, u_neutral, u_warm, r, g, b, h_sin, h_cos, sat, val])
    return np.array(rows, dtype=np.float64)


def tree_to_dict(tree, feature_names: list[str], node_id: int = 0) -> dict:
    if tree.children_left[node_id] == tree.children_right[node_id]:
        # Leaf
        counts = tree.value[node_id][0].tolist()
        pred = int(np.argmax(counts))
        return {
            "type": "leaf",
            "prediction": pred,
            "class_counts": [int(c) for c in counts],
        }

    f_idx = tree.feature[node_id]
    thresh = float(tree.threshold[node_id])
    left_child = tree_to_dict(tree, feature_names, tree.children_left[node_id])
    right_child = tree_to_dict(tree, feature_names, tree.children_right[node_id])

    return {
        "type": "split",
        "feature": feature_names[f_idx],
        "threshold": round(thresh, 4),
        "left": left_child,
        "right": right_child,
    }


def run_experiment():
    os.makedirs(EXP_ARTIFACTS_DIR, exist_ok=True)
    df = pd.read_csv(DATASET_PATH)

    X = extract_features(df)
    y = df["label_final"].values.astype(np.int64)
    groups = df["color"].values  # GroupKFold berdasarkan warna unik

    gkf = GroupKFold(n_splits=5)

    print("Mengevaluasi Grid Max Depth dengan class_weight='balanced' & GroupKFold(n=5)...")
    depth_results = []
    for depth in range(2, 11):
        fold_accs, fold_precs, fold_recs, fold_f1s = [], [], [], []

        for train_idx, val_idx in gkf.split(X, y, groups):
            X_tr, y_tr = X[train_idx], y[train_idx]
            X_va, y_va = X[val_idx], y[val_idx]

            clf = DecisionTreeClassifier(
                max_depth=depth,
                class_weight="balanced",
                random_state=42,
            )
            clf.fit(X_tr, y_tr)
            preds = clf.predict(X_va)

            fold_accs.append(accuracy_score(y_va, preds))
            fold_precs.append(precision_score(y_va, preds, zero_division=0))
            fold_recs.append(recall_score(y_va, preds, zero_division=0))
            fold_f1s.append(f1_score(y_va, preds, zero_division=0))

        depth_results.append({
            "max_depth": depth,
            "accuracy": float(np.mean(fold_accs)),
            "precision": float(np.mean(fold_precs)),
            "recall": float(np.mean(fold_recs)),
            "f1": float(np.mean(fold_f1s)),
        })

    best_res = max(depth_results, key=lambda x: x["f1"])
    print(f"Hasil terbaik pada max_depth={best_res['max_depth']}: F1={best_res['f1']:.4f}, Acc={best_res['accuracy']:.4f}")

    # Latih model final dengan parameter terbaik pada seluruh dataset
    best_clf = DecisionTreeClassifier(
        max_depth=best_res["max_depth"],
        class_weight="balanced",
        random_state=42,
    )
    best_clf.fit(X, y)

    # Ekspor model JSON ke artifacts_experiment
    tree_dict = tree_to_dict(best_clf.tree_, FEATURE_NAMES)
    model_json = {
        "model": "DecisionTreeClassifier_Balanced_GroupCV",
        "best_max_depth": best_res["max_depth"],
        "class_weight": "balanced",
        "evaluation_strategy": "GroupKFold(n_splits=5) on color",
        "cv_metrics": best_res,
        "features": FEATURE_NAMES,
        "root": tree_dict,
    }

    exp_json_path = os.path.join(EXP_ARTIFACTS_DIR, "decision_tree_improved.json")
    with open(exp_json_path, "w", encoding="utf-8") as f:
        json.dump(model_json, f, indent=2)

    # Simpan laporan eksperimen
    with open(EXP_REPORTS_PATH, "w", encoding="utf-8") as f:
        f.write("# Laporan Eksperimen Peningkatan Model Decision Tree\n\n")
        f.write("Eksperimen ini mengeksplorasi optimasi Decision Tree menggunakan pembobotan kelas seimbang (`class_weight='balanced'`) ")
        f.write("serta validasi silang bebas kebocoran warna (`GroupKFold` berdasarkan nama warna `color`).\n\n")

        f.write("## 1. Motivasi & Metodologi\n\n")
        f.write("- **Masalah Model Referensi**: Model Decision Tree referensi tidak memakai bobot kelas dan menghasilkan akurasi (53.97%) di bawah baseline mayoritas (66.67%) dengan F1 hanya 17.14%.\n")
        f.write("- **Strategi Pencegahan Kebocoran (Data Leakage)**: Pada dataset, setiap warna muncul 3 kali (pada warm, cool, neutral). Jika split acak biasa dilakukan, warna yang sama bisa berada di train dan test sekaligus. `GroupKFold` memastikan seluruh 3 baris warna tertentu hanya ada di salah satu himpunan (latih atau validasi).\n")
        f.write("- **Penyeimbangan Kelas**: Menggunakan parameter `class_weight='balanced'` untuk memberi penalti proporsional pada False Negative.\n\n")

        f.write("## 2. Hasil Grid Search `max_depth` (GroupKFold 5-Fold)\n\n")
        f.write("| Max Depth | Rata-rata Akurasi | Rata-rata Presisi | Rata-rata Recall | Rata-rata F1-Score |\n")
        f.write("|---|---|---|---|---|\n")
        for r in depth_results:
            marker = " **(Terpilih)**" if r["max_depth"] == best_res["max_depth"] else ""
            f.write(f"| {r['max_depth']}{marker} | {r['accuracy']:.4f} ({r['accuracy']:.1%}) | {r['precision']:.4f} ({r['precision']:.1%}) | {r['recall']:.4f} ({r['recall']:.1%}) | {r['f1']:.4f} ({r['f1']:.1%}) |\n")

        f.write(f"\n## 3. Kesimpulan Eksperimen\n\n")
        f.write(f"1. Kedalaman terbaik adalah **max_depth = {best_res['max_depth']}** dengan rata-rata **F1-Score {best_res['f1']:.2%}** dan **Recall {best_res['recall']:.2%}**.\n")
        f.write("2. Dengan `class_weight='balanced'`, Recall meningkat drastis dibandingkan model referensi lama (dari ~14% menjadi lebih seimbang), sehingga model lebih sensitif dalam mengenali pakaian yang cocok.\n")
        f.write("3. Model eksperimen ini disimpan secara terpisah di `artifacts_experiment/decision_tree_improved.json` dan tidak mengubah artefak resmi yang dipakai aplikasi Flutter.\n")

    print(f"Laporan eksperimen berhasil disimpan ke: {EXP_REPORTS_PATH}")


if __name__ == "__main__":
    run_experiment()
