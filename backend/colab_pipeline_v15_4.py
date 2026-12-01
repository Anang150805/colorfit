# ==================================================
# CELL 2
# ==================================================
# COLORFIT - INSTALASI RINGAN (TANPA TRAINING)
import sys, importlib.util, subprocess

required = {
    "ultralytics": "ultralytics",
    "sklearn": "scikit-learn",
    "joblib": "joblib",
    "pandas": "pandas"
}
for module, package in required.items():
    if importlib.util.find_spec(module) is None:
        print(f"Menginstal {package}...")
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-q", package])
    else:
        print(f"{package} sudah tersedia.")

import os, json, shutil, warnings
from pathlib import Path
import cv2
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from PIL import Image
from google.colab import files
from ultralytics import YOLO
import joblib
import torch

print("\nCOLORFIT SIAP — tidak ada proses training.")
print("GPU tersedia:", torch.cuda.is_available())
print("OpenCV:", cv2.__version__)

# ==================================================
# CELL 7
# ==================================================
# V2 dilatih menggunakan fitur gender numerik dan usia.
# Dataset menggunakan gender=0 untuk Laki-laki dan gender=1 untuk Perempuan.
# Masukkan data yang diketahui; jangan menebak gender/usia dari foto.
gender_text = input("Jenis kelamin sesuai kategori dataset (L = laki-laki, P = perempuan): ").strip().upper()
if gender_text not in ["L","P"]:
    raise ValueError("Masukkan L atau P.")
gender_value = 0 if gender_text == "L" else 1
age_value = float(input("Usia dalam tahun (angka): ").strip())
if not (1 <= age_value <= 100):
    raise ValueError("Usia harus antara 1 sampai 100 tahun.")
print("Profil untuk fitur regresi siap.")

# ==================================================
# CELL 9
# ==================================================
# =====================================================
# IMAGE PROCESSING — VISUALISASI BERTAHAP, SUMBER WARNA ASLI
# Resize -> Noise Reduction -> Filtering -> Sharpening
# Auto Brightness hanya sebagai fallback deteksi, bukan sumber warna.
# =====================================================

uploaded_original_bgr = cv2.imread(IMAGE_PATH)
if uploaded_original_bgr is None:
    raise ValueError("Foto tidak dapat dibaca.")

def resize_image(bgr, max_side=1280):
    h, w = bgr.shape[:2]
    scale = min(1.0, max_side / max(h, w))
    if scale < 1.0:
        nw, nh = int(round(w * scale)), int(round(h * scale))
        return cv2.resize(bgr, (nw, nh), interpolation=cv2.INTER_AREA)
    return bgr.copy()

def reduce_noise(bgr):
    return cv2.medianBlur(bgr, 3)

def apply_filter(bgr):
    return cv2.bilateralFilter(bgr, d=5, sigmaColor=25, sigmaSpace=25)

def sharpen_image(bgr):
    blurred = cv2.GaussianBlur(bgr, (0, 0), 0.8)
    return cv2.addWeighted(bgr, 1.15, blurred, -0.15, 0)

def adaptive_brightness_for_detection(bgr):
    # Dipakai hanya jika inferensi pada foto asli tidak menemukan objek.
    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB)
    L, A, B = cv2.split(lab)
    mean_l = float(np.mean(L))
    if mean_l >= 125:
        return bgr.copy(), mean_l, False

    clahe = cv2.createCLAHE(
        clipLimit=1.5 if mean_l >= 85 else 2.0,
        tileGridSize=(8, 8)
    )
    L2 = clahe.apply(L)
    enhanced = cv2.cvtColor(
        cv2.merge([L2, A, B]), cv2.COLOR_LAB2BGR
    )
    return enhanced, mean_l, True

# `original_bgr` adalah foto asli setelah resize saja.
# Inilah satu-satunya sumber piksel untuk ekstraksi warna.
original_bgr = resize_image(uploaded_original_bgr)
H, W = original_bgr.shape[:2]

# Tahapan berikut hanya untuk visualisasi akademik.
stage_resize = original_bgr.copy()
stage_denoise = reduce_noise(stage_resize)
stage_filter = apply_filter(stage_denoise)
stage_sharpen = sharpen_image(stage_filter)

# Enhancement terpisah untuk fallback deteksi gelap.
detection_fallback_bgr, original_mean_brightness, brightness_fallback_used = (
    adaptive_brightness_for_detection(original_bgr)
)

print("Ukuran foto asli:", uploaded_original_bgr.shape[1], "x", uploaded_original_bgr.shape[0])
print("Ukuran kerja:", W, "x", H)
print("Brightness LAB-L:", round(original_mean_brightness, 1))
print("Brightness fallback disiapkan:", brightness_fallback_used)
print("SUMBER WARNA: original_bgr (foto asli, resize saja).")

# Thumbnail crop tengah otomatis agar tahapan terlihat seperti referensi.
# Crop hanya untuk tampilan; tidak dipakai untuk inferensi/ekstraksi warna.
def make_processing_preview(image, max_preview_side=480):
    h, w = image.shape[:2]
    scale = min(1.0, max_preview_side / max(h, w))
    if scale < 1.0:
        image = cv2.resize(
            image, (int(w*scale), int(h*scale)),
            interpolation=cv2.INTER_AREA
        )
    return cv2.cvtColor(image, cv2.COLOR_BGR2RGB)

processing_stages = [
    ("Resize", stage_resize),
    ("Noise Reduction", stage_denoise),
    ("Filtering", stage_filter),
    ("Sharpening", stage_sharpen)
]

fig, axes = plt.subplots(1, 4, figsize=(15, 4.2))
for ax, (title, image_bgr) in zip(axes, processing_stages):
    ax.imshow(make_processing_preview(image_bgr))
    ax.set_title(title, fontsize=10, fontweight="medium")
    ax.axis("off")
plt.suptitle("TAHAPAN IMAGE PROCESSING", fontsize=14, fontweight="bold")
plt.tight_layout()
plt.show()

# ==================================================
# CELL 11
# ==================================================
# Muat model terlatih tanpa training ulang.
fashion_model = YOLO(FASHION_WEIGHTS_PATH)
hijab_model = YOLO(HIJAB_WEIGHTS_PATH)

height_artifact = joblib.load(str(HEIGHT_MODEL_PATH))
height_model = height_artifact["model"]
height_feature_columns = height_artifact["feature_columns"]
pose_model_name = height_artifact.get("pose_model_name","yolo11n-pose.pt")
pose_model = YOLO(pose_model_name)

print("Fashion task:", fashion_model.task)
print("Fashion classes:", fashion_model.names)
print("Hijab task:", hijab_model.task)
print("Hijab classes:", hijab_model.names)
print("Height model:", height_artifact.get("selected_regressor"))
print("Jumlah fitur Height V2:", len(height_feature_columns))

if hijab_model.task != "segment":
    raise RuntimeError(
        "Model Hijab bukan model instance segmentation. "
        "Pastikan ZIP yang di-upload berasal dari training YOLOv8 Instance Segmentation."
    )


# ==================================================
# CELL 13
# ==================================================
# =====================================================
# YOLO SEGMENTATION — FOTO ASLI DAHULU
# Fallback brightness hanya jika foto asli gagal mendeteksi.
# Mask tetap diterapkan ke original_bgr untuk mengambil warna asli.
# =====================================================

fashion_result = fashion_model.predict(
    source=original_bgr,
    imgsz=768,
    conf=0.12,
    iou=0.55,
    verbose=False
)[0]

inference_source_used = "original"

if (
    fashion_result.masks is None
    or fashion_result.boxes is None
    or len(fashion_result.boxes) == 0
):
    print("Deteksi pada foto asli belum menemukan objek.")
    if brightness_fallback_used:
        print("Mencoba fallback brightness untuk membantu menemukan mask...")
        fallback_result = fashion_model.predict(
            source=detection_fallback_bgr,
            imgsz=768,
            conf=0.12,
            iou=0.55,
            verbose=False
        )[0]
        if (
            fallback_result.masks is not None
            and fallback_result.boxes is not None
            and len(fallback_result.boxes) > 0
        ):
            fashion_result = fallback_result
            inference_source_used = "brightness_fallback"
        else:
            print("Fallback juga belum menemukan objek.")
    else:
        print("Foto tidak terlalu gelap; periksa posisi dan kualitas foto.")

print("Sumber inferensi:", inference_source_used)
if fashion_result.masks is None or fashion_result.boxes is None or len(fashion_result.boxes) == 0:
    print("Belum ada objek/mask yang terdeteksi. Coba foto full-body dan tidak terhalang.")
else:
    print("Jumlah instance:", len(fashion_result.boxes))
    print("Class map:", fashion_model.names)

# Apapun sumber inferensinya, ekstraksi warna tetap dari original_bgr.
print("Sumber piksel ekstraksi warna: original_bgr (foto asli, tanpa enhancement).")

# ==================================================
# CELL 15
# ==================================================
# =====================================================
# COLORFIT V8 — EKSTRAKSI WARNA FOTO ASLI
# Keluarga warna umum + nama warna lebih variatif
# =====================================================
from sklearn.cluster import KMeans
from matplotlib.colors import CSS4_COLORS, to_rgb

def rgb_to_lab_color(rgb_tuple):
    arr = np.array(rgb_tuple, dtype=np.uint8).reshape(1, 1, 3)
    return cv2.cvtColor(arr, cv2.COLOR_RGB2LAB).astype(np.float32)[0, 0]

CSS_FAMILY_NAMES = {
    "hitam": ["black", "darkslategray", "darkslategrey", "dimgray", "dimgrey"],
    "abu-abu": ["gray", "grey", "silver", "darkgray", "darkgrey", "lightgray",
                "lightgrey", "gainsboro", "slategray", "slategrey", "lightslategray"],
    "putih": ["white", "snow", "honeydew", "azure", "ghostwhite", "whitesmoke",
              "seashell", "mintcream", "aliceblue", "floralwhite"],
    "cokelat": ["brown", "rosybrown", "saddlebrown", "sienna", "chocolate",
                "peru", "tan", "burlywood", "sandybrown"],
    "cream": ["cornsilk", "blanchedalmond", "bisque", "navajowhite", "wheat",
              "beige", "oldlace", "ivory", "antiquewhite", "linen",
              "lemonchiffon", "papayawhip", "moccasin", "peachpuff"],
    "merah": ["indianred", "lightcoral", "salmon", "darksalmon", "lightsalmon",
              "crimson", "red", "firebrick", "darkred", "maroon", "tomato"],
    "oranye": ["coral", "orangered", "darkorange", "orange"],
    "kuning": ["gold", "yellow", "lightyellow", "lightgoldenrodyellow",
               "goldenrod", "darkgoldenrod"],
    "pink": ["pink", "lightpink", "hotpink", "deeppink", "mediumvioletred",
             "palevioletred", "orchid", "fuchsia", "magenta", "mediumorchid",
             "plum", "thistle", "lavenderblush", "mistyrose"],
    "hijau": ["green", "yellowgreen", "chartreuse", "lawngreen", "lime",
              "limegreen", "palegreen", "lightgreen", "mediumspringgreen",
              "springgreen", "mediumseagreen", "seagreen", "forestgreen",
              "darkgreen", "olive", "olivedrab", "darkolivegreen", "darkseagreen",
              "lightseagreen", "teal", "darkkhaki"],
    "biru": ["aqua", "cyan", "lightcyan", "paleturquoise", "aquamarine",
             "turquoise", "mediumturquoise", "darkturquoise", "cadetblue",
             "steelblue", "lightsteelblue", "powderblue", "lightblue", "skyblue",
             "lightskyblue", "deepskyblue", "dodgerblue", "cornflowerblue",
             "mediumslateblue", "royalblue", "blue", "mediumblue", "darkblue",
             "navy", "midnightblue"],
    "ungu": ["lavender", "thistle", "plum", "violet", "orchid", "fuchsia",
             "magenta", "mediumorchid", "mediumpurple", "blueviolet",
             "darkviolet", "darkorchid", "darkmagenta", "purple", "indigo",
             "slateblue", "darkslateblue"]
}

CSS_LOOKUP = {}
for family, shade_names in CSS_FAMILY_NAMES.items():
    for shade_name in shade_names:
        if shade_name in CSS4_COLORS:
            rgb = tuple(int(round(v * 255)) for v in to_rgb(CSS4_COLORS[shade_name]))
            CSS_LOOKUP.setdefault(family, []).append({
                "name": shade_name,
                "rgb": rgb,
                "lab": rgb_to_lab_color(rgb)
            })

def classify_color_family_hsv(hsv_pixels, rgb_pixels=None):
    hsv = np.asarray(hsv_pixels, dtype=np.float32).reshape(-1, 3)
    if len(hsv) == 0:
        return "tidak diketahui"

    h = float(np.median(hsv[:, 0]))
    s = float(np.median(hsv[:, 1]))
    v = float(np.median(hsv[:, 2]))

    rgb = None
    if rgb_pixels is not None and len(rgb_pixels):
        rgb = np.asarray(rgb_pixels, dtype=np.float32).reshape(-1, 3)
        r, g, b = np.median(rgb, axis=0)
    else:
        r = g = b = None

    # 1) Cokelat gelap diperiksa SEBELUM hitam.
    # Ciri: hue merah-oranye/cokelat, saturasi nyata, kanal R > G > B.
    # Ini mencegah dark brown/saddle brown masuk keluarga hitam hanya karena V rendah.
    brown_hue = (3 <= h <= 28)
    brown_chroma = (s >= 38)
    brown_rgb_order = (
        rgb is not None and
        r >= g * 1.10 and
        g >= b * 1.04
    )
    if brown_hue and brown_chroma and (brown_rgb_order or s >= 75):
        return "cokelat"

    # 2) Olive/army harus masuk hijau, bukan kuning/cokelat.
    if rgb is not None:
        green_over_red = g >= (r * 0.90)
        blue_below_green = b <= (g * 0.94)
        olive_hue_band = 18 <= h <= 48
        muted_or_dark = (s >= 28 and v <= 220)
        if olive_hue_band and green_over_red and blue_below_green and muted_or_dark:
            return "hijau"

    # 3) Hitam hanya jika sangat gelap dan hampir tidak memiliki chroma.
    # Untuk kain gelap berwarna, saturasi/hue tetap dipakai agar tidak salah jadi hitam.
    if v <= 42 and s <= 95:
        return "hitam"
    if v <= 62 and s <= 48:
        return "hitam"

    # Netral.
    if s <= 25:
        if v >= 205:
            return "putih"
        if v <= 105:
            return "hitam"
        return "abu-abu"

    # Cream / beige: terang, saturasi rendah sampai sedang.
    if 8 <= h <= 34 and s <= 105 and v >= 145:
        return "cream"

    # Cokelat sedang/terang.
    if 3 <= h <= 28 and s >= 32 and v < 205:
        if rgb is None or (r >= g * 1.06 and g >= b * 1.02):
            return "cokelat"

    if h < 4 or h >= 171:
        return "pink" if (v >= 150 and s <= 150) else "merah"
    if 4 <= h < 11:
        return "merah" if v >= 170 and s >= 140 else "cokelat"
    if 11 <= h < 20:
        return "oranye"
    if 20 <= h < 34:
        return "kuning"
    if 34 <= h < 86:
        return "hijau"
    if 86 <= h < 132:
        return "biru"
    if 132 <= h < 160:
        return "ungu"
    if 160 <= h <= 179:
        return "pink"

    return "tidak diketahui"

def describe_color_variant(family, css_name, hsv_value, rgb_value):
    h_deg, s_pct, v_pct = hsv_value
    css = (css_name or "").lower()

    if family == "hijau":
        if css in {"olive", "olivedrab", "darkolivegreen", "darkkhaki", "yellowgreen"}:
            return "hijau army"
        if v_pct >= 72 and s_pct <= 55:
            return "hijau muda"
        if v_pct <= 42:
            return "hijau tua"
        return "hijau"

    if family == "biru":
        if css in {"navy", "midnightblue", "darkblue"}:
            return "biru navy"
        if v_pct >= 72:
            return "biru muda"
        if v_pct <= 42:
            return "biru tua"
        return "biru"

    if family == "ungu":
        if v_pct >= 72:
            return "ungu muda"
        if v_pct <= 42:
            return "ungu tua"
        return "ungu"

    if family == "pink":
        if v_pct >= 78:
            return "pink muda"
        if v_pct <= 48:
            return "pink tua"
        return "pink"

    if family == "merah":
        if css in {"maroon", "darkred", "firebrick"} or v_pct <= 45:
            return "merah tua"
        if v_pct >= 72:
            return "merah muda"
        return "merah"

    if family == "oranye":
        if v_pct >= 72:
            return "oranye muda"
        if v_pct <= 45:
            return "oranye tua"
        return "oranye"

    if family == "kuning":
        if v_pct >= 78 and s_pct <= 60:
            return "kuning muda"
        if v_pct <= 52:
            return "kuning tua"
        return "kuning"

    if family == "cokelat":
        if css in {"sandybrown", "burlywood", "tan", "peru"} or v_pct >= 62:
            return "cokelat muda"
        if css in {"saddlebrown", "sienna", "chocolate", "brown"} or v_pct <= 48:
            return "cokelat tua"
        return "cokelat"

    if family == "cream":
        if css in {"beige", "linen", "oldlace", "antiquewhite", "wheat"}:
            return "cream beige"
        return "cream"

    if family == "abu-abu":
        if v_pct >= 72:
            return "abu-abu muda"
        if v_pct <= 42:
            return "abu-abu tua"
        return "abu-abu"

    if family == "putih":
        return "putih"
    if family == "hitam":
        return "hitam"
    return family

def extract_color_details(mask, original_bgr):
    """
    Ekstraksi warna dari foto asli.
    Mask dipersempit ke bagian dalam objek, lalu piksel asli dikelompokkan
    untuk mengurangi pengaruh objek lain yang ikut masuk ke mask.
    """
    mask_bool = mask.astype(bool)
    mask_u8 = mask_bool.astype(np.uint8) * 255

    # Erosi lebih kuat untuk mengurangi tepi mask yang rawan tercampur background.
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    inner = cv2.erode(mask_u8, kernel, iterations=2)

    # Jika objek kecil, turunkan erosi agar sampel tidak kosong.
    if cv2.countNonZero(inner) < max(30, int(0.12 * cv2.countNonZero(mask_u8))):
        inner = cv2.erode(mask_u8, np.ones((3, 3), np.uint8), iterations=1)
    if cv2.countNonZero(inner) < 20:
        inner = mask_u8

    sample_mask = inner > 0

    # Nilai warna hanya berasal dari original_bgr.
    pixels_bgr_all = original_bgr[sample_mask]
    if len(pixels_bgr_all) < 20:
        return {
            "color": "tidak diketahui", "display_name": "tidak diketahui",
            "css_name": "unknown", "hex": "#808080", "rgb": [128, 128, 128],
            "hsv": [0, 0, 50], "delta_e": None, "swatch_rgb": [128, 128, 128],
            "color_source": "original_image_pixels",
            "sampling_mask": sample_mask
        }

    # Subsample hanya untuk mempercepat clustering; tidak mengubah nilai warna.
    rng = np.random.default_rng(42)
    if len(pixels_bgr_all) > 12000:
        chosen_idx = rng.choice(len(pixels_bgr_all), 12000, replace=False)
        fit_bgr = pixels_bgr_all[chosen_idx]
    else:
        chosen_idx = np.arange(len(pixels_bgr_all))
        fit_bgr = pixels_bgr_all

    fit_rgb = cv2.cvtColor(
        fit_bgr.reshape(-1, 1, 3), cv2.COLOR_BGR2RGB
    ).reshape(-1, 3)

    # K-Means dipakai untuk memilih kelompok piksel dominan,
    # bukan untuk mengganti/menampilkan warna foto.
    unique_count = len(np.unique(fit_rgb, axis=0))
    k = max(1, min(4, unique_count, len(fit_rgb) // 80 or 1))
    km = KMeans(n_clusters=k, random_state=42, n_init=5)
    labels = km.fit_predict(fit_rgb.astype(np.float32))
    counts = np.bincount(labels)
    dominant_id = int(np.argmax(counts))
    dominant_fit = fit_rgb[labels == dominant_id]

    # Ambil semua piksel dalam mask yang paling dekat dengan pusat cluster dominan.
    # Ini menyingkirkan kelompok warna minor (misalnya tas hitam di mask cardigan merah).
    all_rgb = cv2.cvtColor(
        pixels_bgr_all.reshape(-1, 1, 3), cv2.COLOR_BGR2RGB
    ).reshape(-1, 3).astype(np.float32)

    center = km.cluster_centers_[dominant_id].astype(np.float32)
    distances = np.linalg.norm(all_rgb - center[None, :], axis=1)
    # Batas toleransi adaptif berdasarkan sebaran cluster dominan.
    fit_dist = np.linalg.norm(
        dominant_fit.astype(np.float32) - center[None, :], axis=1
    )
    tolerance = max(24.0, float(np.percentile(fit_dist, 95)) + 8.0)
    selected = distances <= tolerance

    # Hindari hasil terlalu sedikit pada kain bercorak/bertekstur.
    if int(selected.sum()) < max(30, int(0.08 * len(all_rgb))):
        selected = np.zeros(len(all_rgb), dtype=bool)
        selected[distances <= max(38.0, tolerance * 1.35)] = True
    if int(selected.sum()) < 20:
        selected[:] = True

    selected_rgb = all_rgb[selected].astype(np.uint8)
    selected_bgr = selected_rgb[:, ::-1].reshape(-1, 1, 3)
    selected_hsv = cv2.cvtColor(selected_bgr, cv2.COLOR_BGR2HSV).reshape(-1, 3)

    # Median robust dari kelompok warna dominan yang dipilih.
    dominant_rgb = np.median(selected_rgb, axis=0).astype(np.uint8)
    dominant_hsv = np.median(selected_hsv, axis=0).astype(np.uint8)

    family = classify_color_family_hsv(
        dominant_hsv.reshape(1, 3),
        dominant_rgb.reshape(1, 3)
    )

    # Fallback: jika warna dominan tidak diketahui, klasifikasikan seluruh sampel.
    if family == "tidak diketahui":
        all_hsv = cv2.cvtColor(
            pixels_bgr_all.reshape(-1, 1, 3), cv2.COLOR_BGR2HSV
        ).reshape(-1, 3)
        family = classify_color_family_hsv(all_hsv, all_rgb.astype(np.uint8))

    dominant_lab = rgb_to_lab_color(tuple(int(x) for x in dominant_rgb))
    candidates = CSS_LOOKUP.get(family, [])
    if candidates:
        nearest = min(
            candidates,
            key=lambda item: float(np.linalg.norm(dominant_lab - item["lab"]))
        )
        css_name = nearest["name"]
        delta_e = round(float(np.linalg.norm(dominant_lab - nearest["lab"])), 2)
    else:
        css_name, delta_e = "unknown", None

    rgb_tuple = tuple(int(x) for x in dominant_rgb)
    hex_value = "#{:02X}{:02X}{:02X}".format(*rgb_tuple)
    hsv_value = [
        int(dominant_hsv[0] * 2),
        int(round(dominant_hsv[1] / 255 * 100)),
        int(round(dominant_hsv[2] / 255 * 100))
    ]
    display_name = describe_color_variant(family, css_name, hsv_value, rgb_tuple)

    # Simpan mask piksel terpilih untuk panel diagnostik Cell 19.
    selected_full_mask = np.zeros(mask_bool.shape, dtype=bool)
    selected_full_mask[sample_mask] = selected

    return {
        "color": family,
        "display_name": display_name,
        "css_name": css_name,
        "hex": hex_value,
        "rgb": list(rgb_tuple),
        "hsv": hsv_value,
        "delta_e": delta_e,
        "swatch_rgb": list(rgb_tuple),
        "dominant_cluster_ratio": round(float(counts[dominant_id] / len(labels)), 3),
        "selected_pixel_ratio": round(float(selected.mean()), 3),
        "color_source": "original_image_pixels",
        "sampling_mask": selected_full_mask
    }


def mask_color_name(mask, original_bgr):
    return extract_color_details(mask, original_bgr)["display_name"]

print("ColorFit V8: keluarga warna + nama warna yang lebih variatif siap.")

# ==================================================
# CELL 17
# ==================================================
# =====================================================
# SECTION 8 — INTEGRASI HIJAB V2 + FASHION COLORFIT
# Mask hijab dari model spesialis; item lain dari model fashion lama.
# =====================================================

import json
import cv2
import numpy as np
import matplotlib.pyplot as plt

H, W = original_bgr.shape[:2]
names = fashion_model.names
annotated = original_bgr.copy()
detections = []
segmentation_stage_records = []
suppressed_instances = []

def normalize_outfit_name(raw_name):
    key = str(raw_name).strip().lower().replace("_", " ").replace("-", " ")
    aliases = {
        "scarf": "kerudung", "headscarf": "kerudung", "hijab": "kerudung",
        "veil": "kerudung", "head scarf": "kerudung",
        "hat": "topi", "cap": "topi", "beanie": "topi",
        "sneaker": "sepatu", "shoe": "sepatu", "boots": "sepatu",
        "trousers": "celana", "pants": "celana", "jeans": "celana",
        "skirt": "rok", "dress": "dress",
        "coat": "outer", "jacket": "outer", "cardigan": "outer",
        "vest": "vest", "shirt": "baju", "top": "baju", "blouse": "baju"
    }
    return aliases.get(key, key)

def _mask_bbox(mask):
    yy, xx = np.where(mask)
    if len(xx) == 0:
        return None
    return [int(xx.min()), int(yy.min()), int(xx.max()), int(yy.max())]

def _mask_iou(a, b):
    inter = int(np.logical_and(a, b).sum())
    union = int(np.logical_or(a, b).sum())
    return inter / max(union, 1)

# ---------- A. Ambil instance fashion dari model lama ----------
raw_class_names = list(names.values()) if isinstance(names, dict) else list(names)
print("Kelas model fashion:", raw_class_names)

fashion_masks = (
    fashion_result.masks.data.detach().cpu().numpy()
    if fashion_result.masks is not None else []
)
fashion_boxes = fashion_result.boxes
instances = []

CLASS_CONF = {
    "baju": 0.10, "outer": 0.14, "vest": 0.14,
    "celana": 0.12, "rok": 0.12, "dress": 0.12,
    "sepatu": 0.14, "topi": 0.18
}
DEFAULT_CLASS_CONF = 0.14
MIN_MASK_AREA = max(35, int(0.0007 * H * W))

if fashion_boxes is not None and len(fashion_boxes):
    for i, box in enumerate(fashion_boxes):
        if i >= len(fashion_masks):
            continue
        class_id = int(box.cls.item())
        raw_name = names[class_id] if isinstance(names, dict) else names[class_id]
        item_name = normalize_outfit_name(raw_name)
        confidence = float(box.conf.item())

        # Kerudung hanya boleh berasal dari model hijab spesialis.
        if item_name == "kerudung":
            continue
        if confidence < CLASS_CONF.get(item_name, DEFAULT_CLASS_CONF):
            continue

        raw_mask = fashion_masks[i]
        if raw_mask.shape[:2] != (H, W):
            mask = cv2.resize(
                raw_mask.astype(np.uint8), (W, H),
                interpolation=cv2.INTER_NEAREST
            ).astype(bool)
        else:
            mask = raw_mask > 0.5

        if int(mask.sum()) < MIN_MASK_AREA:
            continue

        instances.append({
            "raw_class": str(raw_name),
            "item": item_name,
            "confidence": confidence,
            "mask": mask
        })

# Buang duplikasi lintas kelas hanya jika mask hampir sama persis.
instances.sort(key=lambda z: z["confidence"], reverse=True)
kept_instances = []
for candidate in instances:
    duplicate = None
    for kept in kept_instances:
        if candidate["item"] == kept["item"]:
            continue
        if _mask_iou(candidate["mask"], kept["mask"]) >= 0.94:
            duplicate = kept
            break
    if duplicate is None:
        kept_instances.append(candidate)
    else:
        suppressed_instances.append({
            "removed_class": candidate["raw_class"],
            "kept_class": duplicate["raw_class"],
            "removed_confidence": round(candidate["confidence"], 3),
            "reason": "mask sangat tumpang tindih"
        })

# Gabungkan instance dengan kelas sama; pertahankan semua komponen bermakna.
grouped = {}
for inst in kept_instances:
    grouped.setdefault(inst["item"], []).append(inst)

items_to_draw = []
for item_name, group in grouped.items():
    combined = np.zeros((H, W), dtype=bool)
    for inst in group:
        combined |= inst["mask"]

    # Morphological close ringan, tidak mengubah kontur secara agresif.
    mask_u8 = cv2.morphologyEx(
        combined.astype(np.uint8) * 255,
        cv2.MORPH_CLOSE,
        cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)),
        iterations=1
    )
    combined = mask_u8 > 0
    bbox = _mask_bbox(combined)
    if bbox is None:
        continue

    items_to_draw.append({
        "item": item_name,
        "raw_classes": sorted(set(x["raw_class"] for x in group)),
        "mask": combined,
        "bbox": bbox,
        "confidence": max(x["confidence"] for x in group)
    })

# ---------- B. Segmentasi hijab V2 ----------
HIJAB_CONF = 0.18
HIJAB_IOU = 0.50
HIJAB_IMGSZ = 768

hijab_mask_full = np.zeros((H, W), dtype=bool)
hijab_confidence = 0.0
hijab_instance_count = 0
hijab_model_info = {
    "model": "Hijab Segmentation V2",
    "task": str(getattr(hijab_model, "task", "unknown")),
    "class_names": hijab_model.names,
    "confidence_threshold": HIJAB_CONF,
    "status": "not_detected",
    "method": "dedicated_yolov8_instance_segmentation"
}

hijab_result = hijab_model.predict(
    source=original_bgr,
    imgsz=HIJAB_IMGSZ,
    conf=HIJAB_CONF,
    iou=HIJAB_IOU,
    retina_masks=True,
    verbose=False
)[0]

if hijab_result.masks is not None and hijab_result.boxes is not None and len(hijab_result.boxes):
    hijab_raw_masks = hijab_result.masks.data.detach().cpu().numpy()
    candidates = []

    # Cari prediksi topi dari model fashion sebelum memutuskan apakah mask
    # kepala dari Hijab V2 benar-benar kain hijab atau hanya topi/cap.
    hat_records = [r for r in items_to_draw if r["item"] == "topi"]

    # Area pakaian atas dipakai sebagai petunjuk apakah kain benar-benar
    # menjuntai ke dada, sesuai cakupan anotasi Hijab V2.
    upper_records = [
        r for r in items_to_draw
        if r["item"] in {"baju", "outer", "vest", "dress"}
        and r["bbox"] is not None
        and int(r["mask"].sum()) > 20
    ]

    upper_y1 = min((r["bbox"][1] for r in upper_records), default=None)
    upper_y2 = max((r["bbox"][3] for r in upper_records), default=None)
    upper_h = max(1, int(upper_y2 - upper_y1)) if upper_y1 is not None else None

    for j, raw_mask in enumerate(hijab_raw_masks):
        conf_h = float(hijab_result.boxes.conf[j].item())
        if conf_h < HIJAB_CONF:
            continue

        if raw_mask.shape[:2] != (H, W):
            mask_h = cv2.resize(
                raw_mask.astype(np.uint8), (W, H),
                interpolation=cv2.INTER_NEAREST
            ) > 0
        else:
            mask_h = raw_mask > 0.5

        # Tutup celah kecil dan buang komponen noise sangat kecil.
        mask_u8 = cv2.morphologyEx(
            mask_h.astype(np.uint8) * 255,
            cv2.MORPH_CLOSE,
            cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)),
            iterations=1
        )
        nlab, labels, stats, _ = cv2.connectedComponentsWithStats(
            (mask_u8 > 0).astype(np.uint8), connectivity=8
        )
        if nlab > 1:
            largest_area = int(stats[1:, cv2.CC_STAT_AREA].max())
            clean = np.zeros((H, W), dtype=bool)
            for component_id in range(1, nlab):
                area = int(stats[component_id, cv2.CC_STAT_AREA])
                if area >= max(20, int(0.006 * largest_area)):
                    clean |= labels == component_id
            mask_h = clean

        area_h = int(mask_h.sum())
        if area_h < max(60, int(0.0005 * H * W)):
            continue

        bbox_h = _mask_bbox(mask_h)
        if bbox_h is None:
            continue

        # Ukur bukti kain menjuntai ke area dada. Topi biasanya hanya
        # menghasilkan mask di sekitar kepala dan tidak masuk jauh ke torso.
        drape_ratio = 0.0
        drape_pixels = 0
        required_bottom = None
        drape_valid = False
        yy_h, xx_h = np.where(mask_h)

        if upper_y1 is not None and upper_y2 is not None and upper_h >= 20 and len(yy_h):
            # Ambang umum: kain harus melewati bahu dan masuk ke torso.
            required_bottom = int(upper_y1 + max(12, 0.12 * upper_h))
            drape_pixels = int(np.count_nonzero(yy_h >= required_bottom))
            drape_ratio = drape_pixels / max(area_h, 1)
            extends_to_chest = int(yy_h.max()) >= required_bottom
            drape_valid = bool(
                extends_to_chest
                and drape_pixels >= max(30, int(0.015 * area_h))
            )

        # Hitung overlap mask hijab dengan prediksi topi terkuat.
        best_hat = None
        best_hat_overlap = 0.0
        for hat in hat_records:
            area_hat = int(hat["mask"].sum())
            overlap_ratio = int((hat["mask"] & mask_h).sum()) / max(area_hat, 1)
            if overlap_ratio > best_hat_overlap:
                best_hat_overlap = overlap_ratio
                best_hat = hat

        # Guard utama: bila prediksi topi kuat hampir seluruhnya tertutup
        # mask Hijab V2, tetapi mask V2 tidak menjuntai ke dada, anggap itu
        # false positive topi. Topi dipertahankan, kerudung tidak ditambahkan.
        hat_is_strong = bool(
            best_hat is not None
            and best_hat_overlap >= 0.30
            and float(best_hat["confidence"]) >= max(0.45, conf_h - 0.03)
        )

        # Validasi lebih ketat khusus konflik topi-vs-hijab.
        # Model fashion V14.3 terbukti dapat mengenali topi dengan benar.
        # Karena itu, jika topi kuat overlap dengan mask Hijab V2, mask hijab
        # harus turun lebih jauh ke torso, bukan hanya menutupi kepala.
        strict_drape_bottom = None
        strict_drape_pixels = 0
        strict_drape_ratio = 0.0
        strict_drape_valid = False
        if upper_y1 is not None and upper_h is not None and upper_h >= 20 and len(yy_h):
            strict_drape_bottom = int(upper_y1 + max(22, 0.22 * upper_h))
            strict_drape_pixels = int(np.count_nonzero(yy_h >= strict_drape_bottom))
            strict_drape_ratio = strict_drape_pixels / max(area_h, 1)
            strict_drape_valid = bool(
                int(yy_h.max()) >= strict_drape_bottom
                and strict_drape_pixels >= max(80, int(0.04 * area_h))
            )

        # Bila topi kuat, hanya bukti kain yang benar-benar menjuntai ke
        # dada yang boleh mengalahkan kelas topi. Mask kepala saja ditolak.
        false_hijab_hat_case = bool(
            hat_is_strong and not strict_drape_valid
        )

        if false_hijab_hat_case:
            hijab_model_info.setdefault("rejected_candidates", []).append({
                "confidence": round(conf_h, 4),
                "reason": "mask hanya di area kepala; prediksi topi kuat lebih didukung",
                "topi_confidence": round(float(best_hat["confidence"]), 4),
                "topi_overlap_ratio": round(float(best_hat_overlap), 3),
                "drape_pixels": int(drape_pixels),
                "drape_ratio": round(float(drape_ratio), 4),
                "strict_drape_bottom_y": strict_drape_bottom,
                "strict_drape_pixels": int(strict_drape_pixels),
                "strict_drape_ratio": round(float(strict_drape_ratio), 4),
                "strict_drape_valid": bool(strict_drape_valid),
                "bbox_xyxy": bbox_h
            })
            continue

        candidates.append({
            "mask": mask_h,
            "confidence": conf_h,
            "bbox": bbox_h,
            "drape_valid": bool(drape_valid),
            "drape_pixels": int(drape_pixels),
            "drape_ratio": float(drape_ratio),
            "strict_drape_valid": bool(strict_drape_valid),
            "strict_drape_pixels": int(strict_drape_pixels),
            "strict_drape_ratio": float(strict_drape_ratio),
            "best_hat": best_hat,
            "best_hat_overlap": float(best_hat_overlap)
        })

    if candidates:
        # Gabungkan hanya kandidat yang lolos validasi.
        for candidate in candidates:
            hijab_mask_full |= candidate["mask"]

        hijab_confidence = float(max(c["confidence"] for c in candidates))
        hijab_instance_count = len(candidates)
        hijab_bbox = _mask_bbox(hijab_mask_full)

        if hijab_bbox is not None:
            best_drape_ratio = max(c["drape_ratio"] for c in candidates)
            hijab_model_info.update({
                "status": "detected",
                "instances_merged": hijab_instance_count,
                "confidence": round(hijab_confidence, 4),
                "bbox_xyxy": hijab_bbox,
                "mask_pixels": int(hijab_mask_full.sum()),
                "scope": "visible hijab fabric from head through draped chest fabric",
                "chest_drape_validated": bool(any(c["drape_valid"] for c in candidates)),
                "strict_chest_drape_validated": bool(any(c["strict_drape_valid"] for c in candidates)),
                "drape_ratio": round(float(best_drape_ratio), 4)
            })

            # Kurangi mask hijab dari item pakaian atas agar warna baju/outer
            # tidak tercampur kain hijab.
            upper_items = {"baju", "outer", "vest"}
            for rec in items_to_draw:
                if rec["item"] in upper_items:
                    rec["mask"] &= ~hijab_mask_full
                    rec["bbox"] = _mask_bbox(rec["mask"])

            # Hanya tekan topi jika kandidat hijab lolos validasi kain
            # menjuntai ketat sampai dada. Jika tidak, topi tetap terdeteksi.
            filtered = []
            suppressed_hat = []
            for rec in items_to_draw:
                if rec["item"] == "topi":
                    area_hat = int(rec["mask"].sum())
                    overlap = int((rec["mask"] & hijab_mask_full).sum())
                    overlap_ratio = overlap / max(area_hat, 1)
                    if overlap_ratio >= 0.60 and hijab_model_info.get("strict_chest_drape_validated", False):
                        suppressed_hat.append({
                            "confidence": round(float(rec["confidence"]), 3),
                            "overlap_ratio": round(overlap_ratio, 3),
                            "reason": "overlap tinggi dengan hijab yang tervalidasi menjuntai"
                        })
                        continue
                if rec["bbox"] is not None and int(rec["mask"].sum()) > 20:
                    filtered.append(rec)
            items_to_draw = filtered
            hijab_model_info["suppressed_hat_predictions"] = suppressed_hat

            items_to_draw.append({
                "item": "kerudung",
                "raw_classes": ["hijab_segmentation_v2"],
                "mask": hijab_mask_full.copy(),
                "bbox": hijab_bbox,
                "confidence": hijab_confidence,
                "source": "dedicated_hijab_model"
            })
    else:
        hijab_model_info["reason"] = (
            "Tidak ada kandidat Hijab V2 yang lolos validasi kain menjuntai; "
            "prediksi topi dipertahankan bila tersedia."
        )
else:
    hijab_model_info["reason"] = "Model Hijab V2 tidak menghasilkan mask yang memenuhi threshold."

# ---------- C. Koreksi rok/celana: konservatif + bukti YOLO Pose ----------
# Prinsip:
# 1) Prediksi asli "celana" TIDAK BOLEH diubah menjadi "rok" hanya karena
#    mask tidak memperlihatkan celah antarkaki.
# 2) Prediksi "rok" hanya dikoreksi menjadi "celana" jika ada bukti kuat
#    dua kaki yang terpisah, baik dari mask maupun keypoints pose.
# 3) Jika bukti tidak cukup, pertahankan prediksi asli model (jangan menebak).

def detect_two_leg_gap(mask):
    yy, xx = np.where(mask)
    if len(xx) < 40:
        return False, {"mask_gap_detected": False, "reason": "mask terlalu kecil"}

    x_min, x_max = int(xx.min()), int(xx.max())
    y_min, y_max = int(yy.min()), int(yy.max())
    box_w = max(1, x_max - x_min + 1)
    box_h = max(1, y_max - y_min + 1)
    center = box_w // 2
    y_start = y_min + int(0.48 * box_h)
    y_stop = y_min + int(0.98 * box_h)
    step = max(1, int(0.008 * box_h))

    gaps = []
    checked = 0
    for y in range(y_start, max(y_start + 1, y_stop), step):
        row = mask[y, x_min:x_max + 1].astype(np.uint8)
        checked += 1
        changes = np.diff(np.pad(row, (1, 1)))
        starts = np.where(changes == 1)[0]
        ends = np.where(changes == -1)[0]
        runs = [
            (int(a), int(b)) for a, b in zip(starts, ends)
            if b - a >= max(2, int(0.035 * box_w))
        ]
        left = [r for r in runs if r[0] < center]
        right = [r for r in runs if r[1] > center]
        if left and right:
            left_run = max(left, key=lambda r: r[1] - r[0])
            right_run = max(right, key=lambda r: r[1] - r[0])
            gap = right_run[0] - left_run[1]
            if gap >= max(2, int(0.010 * box_w)):
                gaps.append(gap / box_w)

    ratio = len(gaps) / max(checked, 1)
    median_gap = float(np.median(gaps)) if gaps else 0.0
    is_pants = len(gaps) >= 3 and ratio >= 0.08 and median_gap >= 0.010
    return bool(is_pants), {
        "mask_gap_detected": bool(is_pants),
        "checked_rows": int(checked),
        "two_leg_rows": int(len(gaps)),
        "two_leg_row_ratio": round(float(ratio), 3),
        "median_gap_ratio": round(median_gap, 3)
    }


def _patch_mask_coverage(mask, cx, cy, radius):
    """Rasio piksel mask di sekitar titik pose; koordinat dijaga dalam gambar."""
    h, w = mask.shape[:2]
    cx, cy = int(round(cx)), int(round(cy))
    x1, x2 = max(0, cx-radius), min(w, cx+radius+1)
    y1, y2 = max(0, cy-radius), min(h, cy+radius+1)
    if x2 <= x1 or y2 <= y1:
        return 0.0
    patch = mask[y1:y2, x1:x2]
    return float(patch.mean()) if patch.size else 0.0


def detect_two_leg_pose_evidence(mask, pose_xy=None, pose_conf=None, person_box=None):
    """
    Memeriksa apakah mask pakaian menutupi jalur kedua kaki tetapi menyisakan
    celah di antara kaki pada area lutut-ke-pergelangan.
    Ini bukti pendukung, bukan jaminan klasifikasi.
    """
    if pose_xy is None:
        return False, {"pose_two_leg_detected": False, "pose_reason": "pose tidak tersedia"}

    try:
        xy = np.asarray(pose_xy, dtype=float)
        conf = np.asarray(pose_conf, dtype=float) if pose_conf is not None else np.ones(17)
        if xy.shape[0] < 17:
            raise ValueError("keypoints kurang dari 17")
        # COCO: left/right knee = 13/14, ankle = 15/16.
        required = [13, 14, 15, 16]
        if not all(np.isfinite(xy[k]).all() and conf[k] >= 0.20 for k in required):
            return False, {
                "pose_two_leg_detected": False,
                "pose_reason": "keypoint lutut/pergelangan tidak cukup terlihat"
            }

        yy, xx = np.where(mask)
        if len(xx) < 40:
            return False, {"pose_two_leg_detected": False, "pose_reason": "mask terlalu kecil"}

        garment_w = max(1, int(xx.max()) - int(xx.min()) + 1)
        radius = max(2, int(0.025 * garment_w))
        gap_radius = max(2, int(0.015 * garment_w))
        evidence_rows = []
        tested_rows = 0

        # Empat titik di sepanjang lutut-ke-pergelangan.
        for t in (0.20, 0.40, 0.60, 0.80):
            p_left = xy[13] * (1.0-t) + xy[15] * t
            p_right = xy[14] * (1.0-t) + xy[16] * t

            # Urutkan kiri/kanan berdasarkan posisi x pada foto, bukan anatomi.
            points = sorted([p_left, p_right], key=lambda p: p[0])
            a, b = points[0], points[1]
            row_y = float((a[1] + b[1]) / 2.0)
            gap_width = float(b[0] - a[0])

            if gap_width < max(4.0, 0.055 * garment_w):
                continue

            tested_rows += 1
            cov_a = _patch_mask_coverage(mask, a[0], a[1], radius)
            cov_b = _patch_mask_coverage(mask, b[0], b[1], radius)
            mid_x, mid_y = (a[0]+b[0])/2.0, (a[1]+b[1])/2.0
            cov_mid = _patch_mask_coverage(mask, mid_x, mid_y, gap_radius)

            # Kedua jalur kaki masuk mask, tetapi bagian tengah relatif kosong.
            row_is_pants = (
                cov_a >= 0.30 and cov_b >= 0.30 and cov_mid <= 0.30
            )
            evidence_rows.append({
                "t": t,
                "left_leg_mask_coverage": round(cov_a, 2),
                "right_leg_mask_coverage": round(cov_b, 2),
                "middle_gap_coverage": round(cov_mid, 2),
                "row_supports_pants": bool(row_is_pants)
            })

        positive = sum(r["row_supports_pants"] for r in evidence_rows)
        # Minimal dua baris mendukung agar satu titik noise tidak mengubah kelas.
        is_pants = tested_rows >= 2 and positive >= 2
        return bool(is_pants), {
            "pose_two_leg_detected": bool(is_pants),
            "pose_rows_tested": int(tested_rows),
            "pose_rows_supporting_pants": int(positive),
            "pose_evidence": evidence_rows
        }
    except Exception as exc:
        return False, {
            "pose_two_leg_detected": False,
            "pose_reason": f"pose heuristic gagal: {type(exc).__name__}: {exc}"
        }


# Jalankan YOLO Pose lebih awal agar bisa membantu klasifikasi bawahan.
# Hasilnya dipakai kembali pada Section 9, sehingga tidak perlu inferensi dua kali.
garment_pose_result = None
garment_pose_xy = None
garment_pose_conf = None
garment_person_box = None

try:
    _pose_out = pose_model.predict(
        source=original_bgr, imgsz=640, conf=0.15, verbose=False
    )[0]
    if (
        _pose_out.boxes is not None and len(_pose_out.boxes) > 0
        and _pose_out.keypoints is not None
    ):
        _areas = (
            (_pose_out.boxes.xyxy[:, 2] - _pose_out.boxes.xyxy[:, 0]) *
            (_pose_out.boxes.xyxy[:, 3] - _pose_out.boxes.xyxy[:, 1])
        )
        _pose_idx = int(_areas.argmax().item())
        garment_pose_result = _pose_out
        garment_pose_xy = _pose_out.keypoints.xy[_pose_idx].cpu().numpy()
        garment_pose_conf = (
            _pose_out.keypoints.conf[_pose_idx].cpu().numpy()
            if _pose_out.keypoints.conf is not None else np.ones(17)
        )
        garment_person_box = _pose_out.boxes.xyxy[_pose_idx].cpu().numpy()
except Exception as _pose_exc:
    print("Peringatan: YOLO Pose untuk koreksi rok/celana tidak tersedia:", _pose_exc)

for rec in items_to_draw:
    if rec["item"] not in {"celana", "rok"}:
        continue

    previous = rec["item"]
    mask_gap_pants, mask_metrics = detect_two_leg_gap(rec["mask"])
    pose_gap_pants, pose_metrics = detect_two_leg_pose_evidence(
        rec["mask"], garment_pose_xy, garment_pose_conf, garment_person_box
    )

    # Jangan pernah mengubah prediksi celana menjadi rok hanya karena gap mask
    # tidak terlihat. Koreksi rok -> celana hanya jika bukti dua kaki kuat.
    if previous == "celana":
        final_class = "celana"
        decision_reason = "mempertahankan prediksi asli model celana"
    elif mask_gap_pants or pose_gap_pants:
        final_class = "celana"
        decision_reason = (
            "prediksi rok dikoreksi karena bukti dua kaki "
            "(mask dan/atau pose)"
        )
    else:
        final_class = "rok"
        decision_reason = (
            "prediksi asli rok dipertahankan; bukti dua kaki belum cukup"
        )

    rec["item"] = final_class
    rec["garment_shape_rule"] = {
        "previous_class": previous,
        "final_class": final_class,
        "decision_reason": decision_reason,
        **mask_metrics,
        **pose_metrics
    }

# ---------- D. Gabungkan per kelas, hitung ulang bbox dan ekstrak warna ----------
merged = {}
for rec in items_to_draw:
    if rec["bbox"] is not None:
        merged.setdefault(rec["item"], []).append(rec)

final_items = []
for item_name, records in merged.items():
    combined_mask = np.zeros((H, W), dtype=bool)
    for rec in records:
        combined_mask |= rec["mask"].astype(bool)

    bbox = _mask_bbox(combined_mask)
    if bbox is None or int(combined_mask.sum()) < 20:
        continue

    color_info = extract_color_details(combined_mask, original_bgr)
    item_record = {
        "item": item_name,
        "raw_classes": sorted(set(
            raw for rec in records
            for raw in rec.get("raw_classes", [rec.get("source", "model")])
        )),
        "mask": combined_mask,
        "bbox": bbox,
        "confidence": max(float(rec["confidence"]) for rec in records),
        "color_info": color_info
    }
    rules = [rec["garment_shape_rule"] for rec in records if "garment_shape_rule" in rec]
    if rules:
        item_record["garment_shape_rule"] = rules[0]
    final_items.append(item_record)

# ---------- E. Gambar mask/contour, bounding box dan label callout ----------
BOX_COLORS = {
    "kerudung": (220, 40, 210), "baju": (255, 145, 35),
    "outer": (0, 190, 255), "vest": (255, 190, 30),
    "celana": (40, 210, 70), "rok": (40, 210, 70),
    "dress": (180, 90, 230), "topi": (0, 220, 220),
    "sepatu": (230, 80, 230)
}
LABEL_BG = (35, 35, 39)
occupied_labels = []

def place_label(bbox, text, occupied):
    x1, y1, x2, y2 = bbox
    scale = 0.43 if W >= 500 else 0.34
    thickness = 1
    (tw, th), base = cv2.getTextSize(text, cv2.FONT_HERSHEY_SIMPLEX, scale, thickness)
    while tw + 12 > W - 8 and scale > 0.24:
        scale -= 0.02
        (tw, th), base = cv2.getTextSize(text, cv2.FONT_HERSHEY_SIMPLEX, scale, thickness)

    pad_x, pad_y = 6, 4
    lw, lh = min(W-8, tw+2*pad_x), th+base+2*pad_y
    margin = 4
    candidates = [
        (x1, y1-lh-5, "top"),
        (x2-lw, y1-lh-5, "top"),
        (x1-lw-6, y1, "left"),
        (x2+6, y1, "right"),
        (x1-lw-6, (y1+y2)//2-lh//2, "left"),
        (x2+6, (y1+y2)//2-lh//2, "right"),
        (x1, y2+5, "bottom"),
        (x2-lw, y2+5, "bottom")
    ]

    for px, py, side in candidates:
        px = int(np.clip(px, margin, max(margin, W-lw-margin)))
        py = int(np.clip(py, margin, max(margin, H-lh-margin)))
        rect = (px, py, px+lw, py+lh)
        intersects_object = not (
            rect[2] <= x1 or x2 <= rect[0] or rect[3] <= y1 or y2 <= rect[1]
        )
        intersects_label = any(
            not (rect[2]+2 <= r[0] or r[2]+2 <= rect[0] or
                 rect[3]+2 <= r[1] or r[3]+2 <= rect[1])
            for r in occupied
        )
        if not intersects_object and not intersects_label:
            occupied.append(rect)
            return px, py, rect, side, scale, th, pad_x, pad_y

    # Fallback: susun label di sisi kiri/kanan, tidak saling menimpa.
    py = margin
    while py + lh < H - margin:
        for px in (margin, max(margin, W-lw-margin)):
            rect = (px, py, px+lw, py+lh)
            if not any(not (rect[2]+2 <= r[0] or r[2]+2 <= rect[0] or
                            rect[3]+2 <= r[1] or r[3]+2 <= rect[1]) for r in occupied):
                occupied.append(rect)
                return px, py, rect, "stacked", scale, th, pad_x, pad_y
        py += lh + 3

    px, py = margin, max(margin, H-lh-margin)
    rect = (px, py, px+lw, py+lh)
    occupied.append(rect)
    return px, py, rect, "stacked", scale, th, pad_x, pad_y

# Prioritaskan hijab dan objek lebih tinggi di gambar.
draw_order = sorted(final_items, key=lambda r: (r["item"] != "kerudung", r["bbox"][1]))

for item in draw_order:
    item_name = item["item"]
    mask = item["mask"].astype(np.uint8) * 255
    x1, y1, x2, y2 = item["bbox"]
    color = BOX_COLORS.get(item_name, (190, 190, 40))
    color_info = item["color_info"]

    # Kontur mask mengikuti bentuk objek; fill transparan sangat tipis.
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    cv2.drawContours(annotated, contours, -1, color, 2, cv2.LINE_AA)
    cv2.rectangle(annotated, (x1, y1), (x2, y2), color, 2, cv2.LINE_AA)

    label = f"{item_name}: {color_info['display_name']} ({item['confidence']:.2f})"
    px, py, rect, side, scale, text_h, pad_x, pad_y = place_label(
        item["bbox"], label, occupied_labels
    )
    rx1, ry1, rx2, ry2 = rect

    if side == "left":
        anchor = (x1, int((y1+y2)/2))
        label_anchor = (rx2, int(np.clip(anchor[1], ry1, ry2)))
    elif side == "right":
        anchor = (x2, int((y1+y2)/2))
        label_anchor = (rx1, int(np.clip(anchor[1], ry1, ry2)))
    elif side == "bottom":
        anchor = (int((x1+x2)/2), y2)
        label_anchor = (int(np.clip(anchor[0], rx1, rx2)), ry1)
    else:
        anchor = (int((x1+x2)/2), y1)
        label_anchor = (int(np.clip(anchor[0], rx1, rx2)), ry2)

    cv2.line(annotated, label_anchor, anchor, color, 1, cv2.LINE_AA)
    cv2.rectangle(annotated, (rx1, ry1), (rx2, ry2), LABEL_BG, -1)
    cv2.rectangle(annotated, (rx1, ry1), (rx2, ry2), color, 1)
    cv2.putText(
        annotated, label, (px+pad_x, py+text_h+pad_y),
        cv2.FONT_HERSHEY_SIMPLEX, scale, (255, 255, 255), 1, cv2.LINE_AA
    )

    detection = {
        "item": item_name,
        "raw_model_class": item["raw_classes"],
        "model_source": "Hijab Segmentation V2" if item_name == "kerudung" else "ColorFit fashion model",
        "color": color_info["color"],
        "color_display_name": color_info["display_name"],
        "css_nearest_name": color_info["css_name"],
        "confidence": round(float(item["confidence"]), 3),
        "bbox_xyxy": item["bbox"],
        "mask_pixels": int(item["mask"].sum()),
        "hex": color_info["hex"],
        "rgb": color_info["rgb"],
        "hsv": color_info["hsv"],
        "delta_e_cie76_within_family": color_info["delta_e"],
        "label_side": side
    }
    if "garment_shape_rule" in item:
        detection["garment_shape_rule"] = item["garment_shape_rule"]
    detections.append(detection)

    segmentation_stage_records.append({
        "item": item_name,
        "mask": item["mask"].copy(),
        "color_info": color_info,
        "bbox": item["bbox"]
    })

# Gambar dasar final outfit tanpa kotak estimasi tinggi.
annotated_base = annotated.copy()

plt.figure(figsize=(8, 10))
plt.imshow(cv2.cvtColor(annotated, cv2.COLOR_BGR2RGB))
plt.title("ColorFit V15.2 — Fashion + Hijab Segmentation + Color")
plt.axis("off")
plt.tight_layout()
plt.show()

print("\n=== DIAGNOSTIK HIJAB V2 ===")
print(json.dumps(hijab_model_info, ensure_ascii=False, indent=2))
print("\n=== HASIL DETEKSI COLORFIT ===")
for det in detections:
    print(json.dumps(det, ensure_ascii=False))
print("\nPrediksi fashion awal:", len(instances))
print("Prediksi fashion dipertahankan:", len(kept_instances))
print("Prediksi duplikat ditekan:", len(suppressed_instances))


# ==================================================
# CELL 21
# ==================================================
# V2 dilatih dengan 17 keypoints COCO, fitur framing, fitur panjang segmen,
# serta input gender (0=laki-laki, 1=perempuan) dan age.
KP_NAMES=[
"nose","left_eye","right_eye","left_ear","right_ear",
"left_shoulder","right_shoulder","left_elbow","right_elbow",
"left_wrist","right_wrist","left_hip","right_hip",
"left_knee","right_knee","left_ankle","right_ankle"
]
SEGMENTS=[
(5,6,"shoulder_width"),(11,12,"hip_width"),
(5,11,"left_torso"),(6,12,"right_torso"),
(5,7,"left_upper_arm"),(7,9,"left_forearm"),
(6,8,"right_upper_arm"),(8,10,"right_forearm"),
(11,13,"left_thigh"),(13,15,"left_shin"),
(12,14,"right_thigh"),(14,16,"right_shin")
]

pose_result = garment_pose_result if garment_pose_result is not None else pose_model.predict(source=original_bgr, imgsz=640, conf=0.20, verbose=False)[0]
if pose_result.boxes is None or len(pose_result.boxes)==0 or pose_result.keypoints is None:
    raise RuntimeError("YOLO Pose tidak menemukan orang. Pastikan seluruh tubuh terlihat dan tidak terhalang.")

areas=((pose_result.boxes.xyxy[:,2]-pose_result.boxes.xyxy[:,0])*
       (pose_result.boxes.xyxy[:,3]-pose_result.boxes.xyxy[:,1]))
idx=int(areas.argmax().item())
x1,y1,x2,y2=pose_result.boxes.xyxy[idx].cpu().numpy().astype(float)
bw,bh=max(x2-x1,1.0),max(y2-y1,1.0)
xy=pose_result.keypoints.xy[idx].cpu().numpy()
kpconf=pose_result.keypoints.conf[idx].cpu().numpy() if pose_result.keypoints.conf is not None else np.ones(17)
visible=(kpconf>=0.20)&np.isfinite(xy).all(axis=1)

# ==================================================
# CELL 23
# ==================================================

# =====================================================
# COLORFIT - HEIGHT ESTIMATION + FINAL VISUALIZATION
# V2 MODEL | TANPA TRAINING ULANG
# =====================================================

import pandas as pd
import numpy as np
import cv2
import matplotlib.pyplot as plt


# =====================================================
# 1. EKSTRAKSI FITUR TUBUH
# =====================================================

feat_row = {
    "image_width": W,
    "image_height": H,
    "box_width_fraction": bw / W,
    "box_height_fraction": bh / H,
    "box_area_fraction": (bw * bh) / (W * H),
    "box_center_x": ((x1 + x2) / 2) / W,
    "box_center_y": ((y1 + y2) / 2) / H,
    "box_aspect_ratio": bw / bh,
    "gender": gender_value,
    "age": age_value
}


# =====================================================
# 2. EKSTRAKSI 17 KEYPOINTS
# =====================================================

for k, name in enumerate(KP_NAMES):

    isvis = bool(visible[k] and xy[k, 1] > 0)

    feat_row[f"{name}_x_box"] = (
        float((xy[k, 0] - x1) / bw)
        if isvis else np.nan
    )

    feat_row[f"{name}_y_box"] = (
        float((xy[k, 1] - y1) / bh)
        if isvis else np.nan
    )

    feat_row[f"{name}_x_image"] = (
        float(xy[k, 0] / W)
        if isvis else np.nan
    )

    feat_row[f"{name}_y_image"] = (
        float(xy[k, 1] / H)
        if isvis else np.nan
    )

    feat_row[f"{name}_confidence"] = (
        float(kpconf[k])
        if isvis else 0.0
    )


# =====================================================
# 3. EKSTRAKSI PROPORSI TUBUH
# =====================================================

for a, b, name in SEGMENTS:

    ok = visible[a] and visible[b]

    feat_row[f"{name}_length_box"] = (
        float(np.linalg.norm(xy[a] - xy[b]) / bh)
        if ok else np.nan
    )

    feat_row[f"{name}_length_image"] = (
        float(np.linalg.norm(xy[a] - xy[b]) / H)
        if ok else np.nan
    )


# =====================================================
# 4. PREDIKSI TINGGI BADAN
# =====================================================

X = pd.DataFrame([
    {
        c: feat_row.get(c, np.nan)
        for c in height_feature_columns
    }
])

height_estimate = float(
    height_model.predict(X)[0]
)

print("=" * 45)
print("COLORFIT - HEIGHT ESTIMATION")
print("=" * 45)

print(f"Estimasi tinggi: {height_estimate:.1f} cm")
print(
    "Keypoints terdeteksi:",
    int(visible.sum()),
    "/ 17"
)


# =====================================================
# 5. FUNGSI KOTAK ESTIMASI TINGGI
# =====================================================

def draw_height_box(img, height_cm):

    canvas = img.copy()
    h, w = canvas.shape[:2]

    title = "Estimasi tinggi"
    value = f"{height_cm:.1f} cm"

    font = cv2.FONT_HERSHEY_SIMPLEX

    # Ukuran tulisan kecil dan proporsional
    title_scale = 0.38
    value_scale = 0.55

    title_thick = 1
    value_thick = 1

    (tw1, th1), _ = cv2.getTextSize(
        title, font, title_scale, title_thick
    )

    (tw2, th2), _ = cv2.getTextSize(
        value, font, value_scale, value_thick
    )

    padding = 9

    box_w = max(tw1, tw2) + padding * 2
    box_h = th1 + th2 + 24

    # Posisi kanan atas
    margin = 12

    x1_box = max(margin, w - box_w - margin)
    y1_box = margin

    x2_box = min(w - 1, x1_box + box_w)
    y2_box = min(h - 1, y1_box + box_h)

    # Background transparan
    overlay = canvas.copy()

    cv2.rectangle(
        overlay,
        (x1_box, y1_box),
        (x2_box, y2_box),
        (55, 55, 55),
        -1
    )

    canvas = cv2.addWeighted(
        overlay,
        0.72,
        canvas,
        0.28,
        0
    )

    # Border tipis
    cv2.rectangle(
        canvas,
        (x1_box, y1_box),
        (x2_box, y2_box),
        (145, 130, 115),
        1
    )

    # Label judul
    cv2.putText(
        canvas,
        title,
        (x1_box + padding, y1_box + th1 + 7),
        font,
        title_scale,
        (235, 235, 235),
        title_thick,
        cv2.LINE_AA
    )

    # Angka tinggi badan
    cv2.putText(
        canvas,
        value,
        (x1_box + padding, y1_box + th1 + th2 + 17),
        font,
        value_scale,
        (255, 255, 255),
        value_thick,
        cv2.LINE_AA
    )

    return canvas


# =====================================================
# 6. BUAT GAMBAR FINAL TANPA DUPLIKASI
# =====================================================

# WAJIB menggunakan gambar dasar dari Cell 8
# Jangan menggunakan annotated yang sudah diberi label tinggi.

annotated = draw_height_box(
    annotated_base.copy(),
    height_estimate
)


# =====================================================
# 7. TAMPILKAN HASIL AKHIR COLORFIT
# =====================================================

plt.figure(figsize=(8, 10))

plt.imshow(
    cv2.cvtColor(
        annotated,
        cv2.COLOR_BGR2RGB
    )
)

plt.title(
    "ColorFit - Outfit Color Detection + Height"
)

plt.axis("off")
plt.tight_layout()
plt.show()


# =====================================================
# 8. RINGKASAN HASIL
# =====================================================

print("\n========== HASIL COLORFIT ==========")

print("Deteksi outfit:")

for item in detections:
    print(
        f"- {item['item']}: {item['color']}"
    )

print(
    f"\nEstimasi tinggi badan: "
    f"{height_estimate:.1f} cm"
)

print("====================================")


# ==================================================
# CELL 25
# ==================================================
# Panduan kualitas sederhana untuk membantu user memutuskan apakah foto layak.
ankles=int(visible[15]+visible[16])
knees=int(visible[13]+visible[14])
head=bool(visible[0] or visible[1] or visible[2])
quality_ok=head and ankles>=1 and knees>=1 and visible.sum()>=8
print("Kualitas pose:", "Kandidat layak" if quality_ok else "Foto perlu diulang")
if not quality_ok:
    print("Saran: tampilkan kepala dan kedua kaki, berdiri tegak, hadap kamera, jangan tertutup objek.")
pose_vis=pose_result.plot()
plt.figure(figsize=(8,8))
plt.imshow(cv2.cvtColor(pose_vis,cv2.COLOR_BGR2RGB))
plt.title("YOLO Pose — keypoints tubuh")
plt.axis("off"); plt.show()

