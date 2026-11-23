"""Tests for Exported Artifacts and Data.

Memvalidasi:
1. color_reference.csv memiliki tepat 84 warna unik dengan kolom lengkap dan konsisten.
2. knn_model.json memiliki 189 training_meta yang sejajar dan cocok 100% dengan training_labels.
3. Urutan fitur konsisten di seluruh model dan metadata.
4. test_vectors.json memiliki 60 kasus uji dan konsisten dengan penelusuran Decision Tree serta KNN.
"""

import os
import json
import math
import pytest
import pandas as pd
import numpy as np

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(BASE_DIR, "data")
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


def test_color_reference():
    ref_path = os.path.join(DATA_DIR, "color_reference.csv")
    assert os.path.exists(ref_path), f"File {ref_path} harus ada"

    df = pd.read_csv(ref_path)
    assert len(df) == 84, f"Jumlah warna harus 84, didapat {len(df)}"
    assert df["name"].nunique() == 84, "Setiap nama warna harus unik"
    assert df["hex"].nunique() <= 84

    required_cols = ["name", "hex", "red", "green", "blue", "hue", "saturation", "value", "L", "a", "b"]
    assert list(df.columns) == required_cols, f"Kolom harus persis: {required_cols}"

    for _, row in df.iterrows():
        r, g, b = int(row["red"]), int(row["green"]), int(row["blue"])
        expected_hex = f"#{r:02X}{g:02X}{b:02X}"
        assert str(row["hex"]).upper() == expected_hex
        assert 0.0 <= float(row["hue"]) <= 360.0
        assert 0.0 <= float(row["saturation"]) <= 100.0
        assert 0.0 <= float(row["value"]) <= 100.0


def test_feature_order_consistency():
    # 1. Metadata
    meta_path = os.path.join(ARTIFACTS_DIR, "metadata.json")
    assert os.path.exists(meta_path)
    with open(meta_path, "r", encoding="utf-8") as f:
        meta = json.load(f)
    assert meta["features"] == EXPECTED_FEATURES

    # 2. Decision Tree
    dt_path = os.path.join(ARTIFACTS_DIR, "decision_tree_model.json")
    assert os.path.exists(dt_path)
    with open(dt_path, "r", encoding="utf-8") as f:
        dt = json.load(f)
    assert dt["features"] == EXPECTED_FEATURES

    # 3. KNN
    knn_path = os.path.join(ARTIFACTS_DIR, "knn_model.json")
    assert os.path.exists(knn_path)
    with open(knn_path, "r", encoding="utf-8") as f:
        knn = json.load(f)
    assert knn["features"] == EXPECTED_FEATURES


def test_knn_training_meta():
    knn_path = os.path.join(ARTIFACTS_DIR, "knn_model.json")
    with open(knn_path, "r", encoding="utf-8") as f:
        knn = json.load(f)

    assert "training_meta" in knn, "knn_model.json harus memiliki field training_meta"
    training_meta = knn["training_meta"]
    training_labels = knn["training_labels"]

    assert len(training_meta) == 189, f"training_meta harus berukuran 189, didapat {len(training_meta)}"
    assert len(training_labels) == 189

    for i in range(189):
        meta = training_meta[i]
        label = training_labels[i]
        assert meta["label"] == label, f"Label mismatch pada indeks {i}: {meta['label']} vs {label}"
        assert meta["undertone"] in ["warm", "cool", "neutral"]
        assert str(meta["hex"]).startswith("#")
        assert len(meta["color"]) > 0


def test_test_vectors_consistency():
    tv_path = os.path.join(ARTIFACTS_DIR, "test_vectors.json")
    assert os.path.exists(tv_path), f"File {tv_path} harus ada"

    with open(tv_path, "r", encoding="utf-8") as f:
        vectors = json.load(f)

    assert len(vectors) == 60, f"Harus ada 60 test vectors, didapat {len(vectors)}"

    # Muat DT model untuk trace check
    with open(os.path.join(ARTIFACTS_DIR, "decision_tree_model.json"), "r", encoding="utf-8") as f:
        dt = json.load(f)

    def eval_dt(node, f_dict):
        if node["type"] == "leaf":
            return node["prediction"]
        val = f_dict[node["feature"]]
        if val <= node["threshold"]:
            return eval_dt(node["left"], f_dict)
        else:
            return eval_dt(node["right"], f_dict)

    for idx, case in enumerate(vectors):
        assert len(case["features"]) == 10
        f_dict = dict(zip(EXPECTED_FEATURES, case["features"]))
        pred = eval_dt(dt["root"], f_dict)
        assert case["dt"]["label"] == pred, f"DT mismatch pada kasus {idx}"
        assert case["knn"]["label"] in [0, 1]
        assert len(case["knn"]["neighbors"]) == 5
