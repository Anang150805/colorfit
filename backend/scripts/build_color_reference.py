"""Build Color Reference Table.

Mengambil 84 warna unik dari dataset_outfit_labeled.csv dan menghitung fitur warna
lengkap termasuk CIELAB D65 dari nilai sRGB.
Keluaran disimpan ke data/color_reference.csv dengan kolom:
name,hex,red,green,blue,hue,saturation,value,L,a,b
"""

import os
import pandas as pd
import numpy as np

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE_DIR, "data", "dataset_outfit_labeled.csv")
OUTPUT_PATH = os.path.join(BASE_DIR, "data", "color_reference.csv")


def rgb_to_cielab(r: int, g: int, b: int) -> tuple[float, float, float]:
    """Konversi sRGB [0..255] ke CIELAB (D65 standard illuminant)."""
    # 1. Linearize sRGB
    r_lin = r / 255.0
    g_lin = g / 255.0
    b_lin = b / 255.0

    def pivot_rgb(c: float) -> float:
        return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92

    R = pivot_rgb(r_lin)
    G = pivot_rgb(g_lin)
    B = pivot_rgb(b_lin)

    # 2. Convert to CIEXYZ (D65)
    X = (R * 0.4124564 + G * 0.3575761 + B * 0.1804375) * 100.0
    Y = (R * 0.2126729 + G * 0.7151522 + B * 0.0721750) * 100.0
    Z = (R * 0.0193339 + G * 0.1191920 + B * 0.9503041) * 100.0

    # D65 standard reference white
    Xn = 95.047
    Yn = 100.000
    Zn = 108.883

    # 3. Convert XYZ to CIELAB
    delta = 6.0 / 29.0
    delta_cubed = delta ** 3
    factor = 3.0 * (delta ** 2)

    def f(t: float) -> float:
        return t ** (1.0 / 3.0) if t > delta_cubed else (t / factor) + (4.0 / 29.0)

    fx = f(X / Xn)
    fy = f(Y / Yn)
    fz = f(Z / Zn)

    L = 116.0 * fy - 16.0
    a = 500.0 * (fx - fy)
    b_lab = 200.0 * (fy - fz)

    return round(float(L), 4), round(float(a), 4), round(float(b_lab), 4)


def build_color_reference():
    print(f"Membaca dataset dari: {DATASET_PATH}")
    df = pd.read_csv(DATASET_PATH)

    # Validasi keberadaan kolom wajib
    required_cols = {"color", "hex_code", "red", "green", "blue", "hue", "saturation", "value"}
    assert required_cols.issubset(set(df.columns)), f"Dataset harus memiliki kolom: {required_cols}"

    # Ambil baris unik per warna
    unique_colors = df.drop_duplicates(subset=["color"]).copy()
    unique_colors = unique_colors.sort_values(by="color").reset_index(drop=True)

    print(f"Ditemukan {len(unique_colors)} warna unik.")
    assert len(unique_colors) == 84, f"Diharapkan 84 warna unik, namun ditemukan {len(unique_colors)}"

    records = []
    for _, row in unique_colors.iterrows():
        name = str(row["color"]).strip()
        hex_code = str(row["hex_code"]).strip().upper()
        r = int(row["red"])
        g = int(row["green"])
        b = int(row["blue"])
        hue = round(float(row["hue"]), 4)
        sat = round(float(row["saturation"]), 4)
        val = round(float(row["value"]), 4)

        # Validasi konsistensi HEX dengan RGB
        expected_hex = f"#{r:02X}{g:02X}{b:02X}"
        assert hex_code == expected_hex, f"HEX tidak cocok dengan RGB untuk {name}: {hex_code} vs {expected_hex}"

        # Validasi rentang nilai
        assert 0.0 <= hue <= 360.0, f"Hue di luar rentang [0, 360] untuk {name}: {hue}"
        assert 0.0 <= sat <= 100.0, f"Saturation di luar rentang [0, 100] untuk {name}: {sat}"
        assert 0.0 <= val <= 100.0, f"Value di luar rentang [0, 100] untuk {name}: {val}"

        # Hitung CIELAB
        lab_L, lab_a, lab_b = rgb_to_cielab(r, g, b)

        records.append({
            "name": name,
            "hex": hex_code,
            "red": r,
            "green": g,
            "blue": b,
            "hue": hue,
            "saturation": sat,
            "value": val,
            "L": lab_L,
            "a": lab_a,
            "b": lab_b,
        })

    ref_df = pd.DataFrame(records)

    # Validasi akhir: tepat 1 HEX per warna
    color_hex_counts = ref_df.groupby("name")["hex"].nunique()
    assert (color_hex_counts == 1).all(), "Ada warna yang memiliki lebih dari satu HEX!"

    os.makedirs(os.path.dirname(OUTPUT_PATH), exist_ok=True)
    ref_df.to_csv(OUTPUT_PATH, index=False)
    print(f"Berhasil menyimpan color reference ke: {OUTPUT_PATH} ({len(ref_df)} baris)")


if __name__ == "__main__":
    build_color_reference()
