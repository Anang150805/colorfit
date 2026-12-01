import os
import sys
import shutil
import joblib
import m2cgen as m2c
from ultralytics import YOLO

# Naikkan batas rekursi untuk pohon yang dalam
sys.setrecursionlimit(100000)

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODELS_DIR = os.path.join(BASE_DIR, "models")
MOBILE_SERVICES_DIR = os.path.abspath(os.path.join(BASE_DIR, "..", "mobile", "lib", "app", "services"))
MOBILE_ASSETS_DIR = os.path.abspath(os.path.join(BASE_DIR, "..", "mobile", "assets", "models"))

os.makedirs(MOBILE_SERVICES_DIR, exist_ok=True)
os.makedirs(MOBILE_ASSETS_DIR, exist_ok=True)

# 1. EKSPOR HEIGHT REGRESSOR V2 (Per Pohon -> height_rf_model.dart)
print("[1/4] Mengonversi height_regressor_v2.pkl ke Dart...")
pkl_path = os.path.join(MODELS_DIR, "height_regressor_v2.pkl")
artifact = joblib.load(pkl_path)

pipeline = artifact["model"]
feature_columns = list(artifact["feature_columns"])
pose_model_name = artifact.get("pose_model_name", "yolo11n-pose.pt")

steps = list(pipeline.named_steps.values())
imputer = steps[0]
rf_model = steps[-1]
medians = imputer.statistics_.tolist()
n_trees = len(rf_model.estimators_)

print(f"    Jumlah pohon Random Forest: {n_trees} | Jumlah fitur: {len(feature_columns)}")

dart_output_path = os.path.join(MOBILE_SERVICES_DIR, "height_rf_model.dart")
with open(dart_output_path, "w", encoding="utf-8") as f:
    f.write("// GENERATED CODE - DO NOT MODIFY BY HAND\n")
    f.write(f"// Pose Model: {pose_model_name} | Total Fitur: {len(feature_columns)} | Trees: {n_trees}\n\n")
    f.write(f"const List<String> kHeightFeatureColumns = {feature_columns};\n\n")
    f.write(f"const List<double> kHeightFeatureMedians = {medians};\n\n")

    # Ekspor tiap DecisionTreeRegressor secara terpisah agar tidak RecursionError
    for idx, estimator in enumerate(rf_model.estimators_):
        tree_code = m2c.export_to_dart(estimator)
        # Ubah nama fungsi default `double score(List<double> input)` menjadi `_treeScore{idx}`
        tree_code = tree_code.replace("double score(List<double> input)", f"double _treeScore{idx}(List<double> input)")
        f.write(tree_code + "\n")

    # Fungsi gabungan rata-rata seluruh pohon
    f.write("double score(List<double> input) {\n")
    f.write("  double sum = 0.0;\n")
    for idx in range(n_trees):
        f.write(f"  sum += _treeScore{idx}(input);\n")
    f.write(f"  return sum / {n_trees}.0;\n")
    f.write("}\n\n")

    f.write("""double predictHeightFromFeatures(List<double> rawFeatures) {
  final cleanFeatures = List<double>.generate(kHeightFeatureColumns.length, (i) {
    final val = i < rawFeatures.length ? rawFeatures[i] : double.nan;
    if (val.isNaN || val.isInfinite) {
      return kHeightFeatureMedians[i];
    }
    return val;
  });
  return score(cleanFeatures);
}
""")

print(f" -> Berhasil! Tersimpan di: {dart_output_path}")

# 2. EKSPOR 3 MODEL YOLO (.pt -> .tflite)
yolo_targets = [
    ("best.pt", "best.tflite", 320),
    ("hijab_best.pt", "hijab_best.tflite", 320),
    (pose_model_name, "yolo11n_pose.tflite", 320),
]

for idx, (pt_name, tflite_name, img_sz) in enumerate(yolo_targets, start=2):
    print(f"[{idx}/4] Mengonversi {pt_name} ke TFLite...")
    local_pt = os.path.join(MODELS_DIR, pt_name)
    model_source = local_pt if os.path.exists(local_pt) else pt_name

    model = YOLO(model_source)
    if hasattr(model, "names"):
        print(f"    Kelas {pt_name}: {model.names}")

    exported_path = model.export(format="tflite", imgsz=img_sz)
    target_tflite = os.path.join(MOBILE_ASSETS_DIR, tflite_name)

    if os.path.isfile(exported_path) and exported_path.endswith(".tflite"):
        shutil.copy2(exported_path, target_tflite)
    else:
        for root, _, files in os.walk(os.path.dirname(exported_path)):
            for file in files:
                if file.endswith(".tflite") and "float32" in file:
                    shutil.copy2(os.path.join(root, file), target_tflite)
                    break
    print(f" -> Tersimpan di: {target_tflite}")

print("\nSELESAI! Cek folder mobile/lib/app/services/ dan mobile/assets/models/.")