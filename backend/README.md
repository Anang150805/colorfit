# ColorFit Offline Developer Toolkit

Repositori ini berfungsi sebagai **toolkit offline developer** (Python) untuk memproses dataset palet pakaian, mengekspor model machine learning dalam format JSON independen platform, mengevaluasi kinerja model secara kuantitatif, dan menyinkronkan artefak ke aplikasi mobile Flutter (`mobile/assets/` dan `mobile/test/fixtures/`).

> [!NOTE]
> Seluruh proses inferensi Computer Vision dan Machine Learning saat ini berjalan **on-device secara lokal di Flutter** (tanpa server Flask saat aplikasi berjalan). Implementasi server Flask lama diarsipkan di `backend/legacy_server/`.

---

## 1. Struktur Folder

```
backend/
├── data/
│   ├── dataset_outfit_labeled.csv    # Dataset sintetis outfit (252 baris)
│   └── color_reference.csv           # 84 warna unik + sRGB + HSV + CIELAB D65
├── reference_model/                  # Model referensi awal (JSON & CSV)
├── artifacts/                        # Artefak resmi yang diekspor untuk mobile
│   ├── decision_tree_model.json      # Pohon keputusan hierarkis
│   ├── knn_model.json                # KNN + training_meta (189/189 vektor cocok)
│   ├── test_vectors.json             # 60 kasus uji verifikasi silang
│   ├── metadata.json
│   ├── perbandingan_model.csv
│   └── aturan_decision_tree.txt
├── artifacts_experiment/             # Hasil eksperimen model alternatif (opsional)
├── reports/
│   ├── evaluasi.md                   # Laporan evaluasi kuantitatif mendalam
│   ├── eksperimen.md                 # Laporan eksperimen GroupKFold & balanced weights
│   └── confusion_matrix.png          # Grafik confusion matrix data uji
├── scripts/
│   ├── build_color_reference.py      # Membuat data/color_reference.csv
│   ├── export_artifacts.py           # Ekspor model & rekonstruksi training_meta
│   ├── evaluate.py                   # Evaluasi data uji (63 sampel) & plot CM
│   ├── make_test_vectors.py          # Membuat 60 vektor uji verifikasi silang
│   ├── sync_to_mobile.py             # Salin artefak ke folder mobile/
│   └── experiment_improved.py        # Eksperimen perbaikan model Decision Tree
├── tests/
│   └── test_export.py                # Unit test pytest validasi konsistensi data & model
├── legacy_server/                    # Arsip server Flask lama
└── requirements.txt                  # Dependensi Python toolkit
```

---

## 2. Setup Virtual Environment

Pastikan Python 3.9+ telah terpasang di sistem:

```bash
# Buka direktori backend
cd c:\Users\USER\colorfit\backend

# Buat virtual environment (jika belum ada)
python -m venv venv

# Aktifkan virtual environment
# Windows PowerShell:
.\venv\Scripts\Activate.ps1

# Install dependensi
pip install -r requirements.txt
```

---

## 3. Urutan Eksekusi Skrip Toolkit

Jalankan skrip-skrip berikut secara berurutan:

```bash
# 1. Ekstrak 84 warna unik dan hitung nilai CIELAB D65
python scripts/build_color_reference.py

# 2. Ekspor model JSON dan rekonstruksi 189 training_meta KNN
python scripts/export_artifacts.py

# 3. Evaluasi model pada 63 data uji independen & buat laporan/grafik
python scripts/evaluate.py

# 4. Buat 60 vektor pengujian verifikasi silang
python scripts/make_test_vectors.py

# 5. Salin data, model, dan fixture ke proyek mobile Flutter
python scripts/sync_to_mobile.py

# 6. Jalankan unit test validasi dengan pytest
pytest tests/ -v

# 7. (Opsional) Jalankan eksperimen peningkatan Decision Tree
python scripts/experiment_improved.py
```

---

## 4. Format JSON Model

### Decision Tree (`decision_tree_model.json`)
Pohon keputusan disimpan dalam representasi simpul hierarkis rekursif:
```json
{
  "model": "DecisionTreeClassifier",
  "features": [
    "undertone_cool", "undertone_neutral", "undertone_warm",
    "red", "green", "blue", "hue_sin", "hue_cos", "saturation", "value"
  ],
  "root": {
    "type": "split",
    "feature": "value",
    "threshold": 39.6,
    "left": {
      "type": "split",
      "feature": "undertone_cool",
      "threshold": 0.5,
      "left": { "type": "leaf", "prediction": 0, "class_counts": [17, 0] },
      "right": { "type": "leaf", "prediction": 1, "class_counts": [0, 11] }
    },
    "right": { ... }
  }
}
```
- **Kaidah Penelusuran**: Jika `nilai_fitur <= threshold`, telusuri cabang `left`; selain itu telusuri cabang `right`.
- **Leaf**: Menghasilkan `prediction` (0 = Tidak Cocok, 1 = Cocok).

### KNN (`knn_model.json`)
Menyimpan parameter scaler, 189 vektor data latih, dan metadata yang direkonstruksi:
```json
{
  "model": "KNeighborsClassifier",
  "k": 5,
  "weights": "distance",
  "features": [...],
  "classes": [0, 1],
  "scaler": { "mean": [...], "scale": [...] },
  "training_vectors": [[...], ...],
  "training_labels": [0, 1, ...],
  "training_meta": [
    {
      "color": "amber",
      "hex": "#FFBF00",
      "undertone": "warm",
      "label": 1
    },
    ...
  ]
}
```
- **Kaidah Inferensi**:
  1. Standarisasi vektor masukan: `(x - mean) / scale`.
  2. Hitung jarak Euclidean ke seluruh `training_vectors`.
  3. Ambil 5 tetangga terdekat. Jika jarak terdekat adalah `0.0`, langsung gunakan label tetangga tersebut.
  4. Jika jarak > 0, berikan bobot `1.0 / distance` untuk masing-masing kelas. Kelas dengan total bobot tertinggi menjadi prediksi.

---

## 5. Ringkasan Temuan Evaluasi (Jujur & Kuantitatif)

Berdasarkan evaluasi terhadap 63 sampel data uji independen (25% stratified test split):

1. **Kinerja Kuantitatif**:
   - **Baseline Mayoritas (Kelas 0)**: Akurasi = **66.67%** (karena rasio kelas 2:1 pada dataset).
   - **Decision Tree**: Akurasi = **53.97%**, Presisi = **21.43%**, Recall = **14.29%**, F1 = **17.14%**.
   - **KNN (k=5, Distance-Weighted)**: Akurasi = **74.60%**, Presisi = **61.90%**, Recall = **61.90%**, F1 = **61.90%**.

2. **Temuan Kritis**:
   - **Decision Tree berada di bawah baseline mayoritas**. Model ini terlalu konservatif dan menghasilkan banyak False Negatives (FN = 18 dari 21 sampel positif). Hal ini wajar terjadi karena model referensi dilatih tanpa penyeimbangan bobot kelas (`class_weight='balanced'`).
   - **KNN unggul signifikan** dengan akurasi 74.60% dan F1-Score 61.90%.
   - **Sifat Dataset**: Dataset outfit berlabel berukuran 252 baris dan disusun dari aturan teori warna sintetis (setiap 84 warna muncul tepat 3 kali untuk masing-masing undertone). Oleh karena itu, metrik tinggi pada KNN mencerminkan kedekatan geometris ruang warna pada data sintetis, bukan validasi pakar gaya busana riil.
