import 'dart:math';
import 'package:mobile/app/services/height_rf_model.dart';

class HeightEstimatorService {
  static const List<String> kpNames = [
    'nose',
    'left_eye',
    'right_eye',
    'left_ear',
    'right_ear',
    'left_shoulder',
    'right_shoulder',
    'left_elbow',
    'right_elbow',
    'left_wrist',
    'right_wrist',
    'left_hip',
    'right_hip',
    'left_knee',
    'right_knee',
    'left_ankle',
    'right_ankle',
  ];

  static const List<List<dynamic>> segments = [
    [5, 6, 'shoulder_width'],
    [11, 12, 'hip_width'],
    [5, 11, 'left_torso'],
    [6, 12, 'right_torso'],
    [5, 7, 'left_upper_arm'],
    [7, 9, 'left_forearm'],
    [6, 8, 'right_upper_arm'],
    [8, 10, 'right_forearm'],
    [11, 13, 'left_thigh'],
    [13, 15, 'left_shin'],
    [12, 14, 'right_thigh'],
    [14, 16, 'right_shin'],
  ];

  static double estimateHeightCm({
    required String gender,
    required int age,
    required int imageWidth,
    required int imageHeight,
    required List<double> personBox,
    required List<List<double>> keypoints,
  }) {
    final double w = imageWidth.toDouble();
    final double h = imageHeight.toDouble();
    final double x1 = personBox[0];
    final double y1 = personBox[1];
    final double x2 = personBox[2];
    final double y2 = personBox[3];
    final double bw = max(x2 - x1, 1.0);
    final double bh = max(y2 - y1, 1.0);

    final double genderValue = (gender.toUpperCase() == 'L') ? 0.0 : 1.0;
    final double ageValue = age.toDouble();

    final Map<String, double> featMap = {
      'image_width': w,
      'image_height': h,
      'box_width_fraction': bw / w,
      'box_height_fraction': bh / h,
      'box_area_fraction': (bw * bh) / (w * h),
      'box_center_x': ((x1 + x2) / 2.0) / w,
      'box_center_y': ((y1 + y2) / 2.0) / h,
      'box_aspect_ratio': bw / bh,
      'gender': genderValue,
      'age': ageValue,
    };

    final List<bool> visible = List<bool>.filled(17, false);
    for (int k = 0; k < 17; k++) {
      final String name = kpNames[k];
      final double kx = keypoints[k][0];
      final double ky = keypoints[k][1];
      final double kconf = keypoints[k][2];

      final bool isVis = kconf >= 0.20 && kx.isFinite && ky.isFinite && ky > 0;
      visible[k] = isVis;

      featMap['${name}_x_box'] = isVis ? (kx - x1) / bw : double.nan;
      featMap['${name}_y_box'] = isVis ? (ky - y1) / bh : double.nan;
      featMap['${name}_x_image'] = isVis ? kx / w : double.nan;
      featMap['${name}_y_image'] = isVis ? ky / h : double.nan;
      featMap['${name}_confidence'] = isVis ? kconf : 0.0;
    }

    for (final seg in segments) {
      final int a = seg[0] as int;
      final int b = seg[1] as int;
      final String name = seg[2] as String;

      final bool ok = visible[a] && visible[b];
      if (ok) {
        final double dx = keypoints[a][0] - keypoints[b][0];
        final double dy = keypoints[a][1] - keypoints[b][1];
        final double dist = sqrt(dx * dx + dy * dy);
        featMap['${name}_length_box'] = dist / bh;
        featMap['${name}_length_image'] = dist / h;
      } else {
        featMap['${name}_length_box'] = double.nan;
        featMap['${name}_length_image'] = double.nan;
      }
    }

    final List<double> rawFeatures = kHeightFeatureColumns
        .map((colName) => featMap[colName] ?? double.nan)
        .toList();

    final double predicted = predictHeightFromFeatures(rawFeatures);
    return double.parse(predicted.toStringAsFixed(1));
  }
}