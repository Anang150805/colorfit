import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:mobile/app/models/detection_result.dart';
import 'package:mobile/app/services/colab_color_extractor.dart';
import 'package:mobile/app/services/height_estimator_service.dart';

const double kMaxDeltaE = 25.0;

class VisionService {
  static Map<String, List<dynamic>>? _cssColorLookup;
  static Interpreter? _fashionInterpreter;
  static Interpreter? _hijabInterpreter;
  static Interpreter? _poseInterpreter;

  static const List<String> _fashionClasses = [
    'baju',
    'outer',
    'vest',
    'celana',
    'rok',
    'dress',
    'kerudung',
    'topi',
    'sepatu',
  ];

  static Future<void> ensureInitialized() async {
    if (_cssColorLookup == null) {
      try {
        final jsonStr =
            await rootBundle.loadString('assets/data/css_color_lookup.json');
        final Map<String, dynamic> decoded = jsonDecode(jsonStr);
        _cssColorLookup = {};
        decoded.forEach((family, shades) {
          _cssColorLookup![family] = (shades as List)
              .map((s) => Map<String, dynamic>.from(s as Map))
              .toList();
        });
      } catch (e) {
        debugPrint('[VisionService] Warning css_color_lookup: $e');
      }
    }

    _fashionInterpreter ??=
        await Interpreter.fromAsset('assets/models/best.tflite');
    _hijabInterpreter ??=
        await Interpreter.fromAsset('assets/models/hijab_best.tflite');
    _poseInterpreter ??=
        await Interpreter.fromAsset('assets/models/yolo11n_pose.tflite');
  }

  static Future<DetectionResult> processImage({
    required Uint8List imageBytes,
    required String fileName,
    required String source,
    Rect? roiNormalized,
    String gender = 'L',
    int age = 21,
  }) async {
    await ensureInitialized();
    final stopwatch = Stopwatch()..start();

    final fInShape = _fashionInterpreter!.getInputTensor(0).shape;
    final hInShape = _hijabInterpreter!.getInputTensor(0).shape;
    final pInShape = _poseInterpreter!.getInputTensor(0).shape;

    final prep = await compute(_prepareWorkImage, {
      'imageBytes': imageBytes,
      'roi': roiNormalized != null
          ? [
              roiNormalized.left,
              roiNormalized.top,
              roiNormalized.width,
              roiNormalized.height
            ]
          : null,
      'fInShape': fInShape,
      'hInShape': hInShape,
      'pInShape': pInShape,
    });

    final int W = prep['W'];
    final int H = prep['H'];
    final int fullW = prep['fullW'];
    final int fullH = prep['fullH'];
    final int origW = prep['origW'];
    final int origH = prep['origH'];
    final Uint8List workRgbBytes = prep['workRgbBytes'];

    final fashionRaw = _runSegInference(
      interpreter: _fashionInterpreter!,
      prepPack: prep['fashionPack'],
      numClasses: _fashionClasses.length,
    );

    final hijabRaw = _runSegInference(
      interpreter: _hijabInterpreter!,
      prepPack: prep['hijabPack'],
      numClasses: 1,
    );

    // Pose selalu dijalankan pada GAMBAR UTUH (fullW x fullH) sesuai dataset training
    final poseFullRaw = _runPoseInference(
      interpreter: _poseInterpreter!,
      prepPack: prep['poseFullPack'],
      workW: fullW,
      workH: fullH,
    );

    // Proyeksi keypoints gambar utuh ke koordinat workImg untuk visualisasi skeleton
    final List<dynamic> cropOffset = prep['cropOffset'];
    final double offX = (cropOffset[0] as num).toDouble();
    final double offY = (cropOffset[1] as num).toDouble();
    final double scaleWork = (cropOffset[2] as num).toDouble();

    final List<List<double>> keypointsWork =
        (poseFullRaw['keypoints17'] as List).map((kp) {
      final double kx = ((kp[0] as num).toDouble() - offX) * scaleWork;
      final double ky = ((kp[1] as num).toDouble() - offY) * scaleWork;
      final double conf = (kp[2] as num).toDouble();
      return [
        kx.clamp(0.0, W - 1.0),
        ky.clamp(0.0, H - 1.0),
        conf,
      ];
    }).toList();

    final Map<String, dynamic> finalData = await compute(_postProcessPipeline, {
      'workRgbBytes': workRgbBytes,
      'W': W,
      'H': H,
      'fPackMeta': {
        'targetSize': prep['fashionPack']['targetSize'],
        'scale': prep['fashionPack']['scale'],
        'padX': prep['fashionPack']['padX'],
        'padY': prep['fashionPack']['padY'],
      },
      'hPackMeta': {
        'targetSize': prep['hijabPack']['targetSize'],
        'scale': prep['hijabPack']['scale'],
        'padX': prep['hijabPack']['padX'],
        'padY': prep['hijabPack']['padY'],
      },
      'fashionRaw': fashionRaw,
      'hijabRaw': hijabRaw,
      'keypointsWork': keypointsWork,
      'cssLookup': _cssColorLookup,
    });

    final List<double> personBoxFull =
        List<double>.from(poseFullRaw['personBox']);
    final List<List<double>> keypointsFull =
        (poseFullRaw['keypoints17'] as List)
            .map((e) => List<double>.from(e))
            .toList();

    // Auto-koreksi gender jika terdeteksi kerudung & gender masih default 'L'
    final bool hasHijab = (finalData['detectedItems'] as List)
        .any((it) => (it['item'] as String).toLowerCase() == 'kerudung');
    final String effectiveGender =
        (hasHijab && gender.toUpperCase() == 'L') ? 'P' : gender;

    final double estimatedHeight = HeightEstimatorService.estimateHeightCm(
      gender: effectiveGender,
      age: age,
      imageWidth: fullW,
      imageHeight: fullH,
      personBox: personBoxFull,
      keypoints: keypointsFull,
    );

    final Uint8List annotatedFinalBytes = await compute(_renderFinalWithHeight, {
      'annotatedBasePng': finalData['annotatedBasePng'],
      'heightCm': estimatedHeight,
    });

    final processingSteps = (finalData['processingSteps'] as List)
        .map((s) => StepThumbnail(
              label: s['label'],
              subtitle: s['subtitle'] ?? '',
              pngBytes: s['bytes'],
            ))
        .toList();

    final segmentationMasks = (finalData['segmentationMasks'] as List)
        .map((m) => OutfitSegmentMask(
              label: m['label'],
              maskBytes: m['bytes'],
            ))
        .toList();

    final detectedItems = (finalData['detectedItems'] as List)
        .map((it) => OutfitItemDetection(
              item: it['item'],
              colorName: it['colorName'],
              hex: it['hex'],
              rgb: List<int>.from(it['rgb']),
              hsv: List<double>.from(it['hsv']),
              confidence: (it['confidence'] as num).toDouble(),
              pixelCount: (it['pixelCount'] as num).toInt(),
              cropImageBytes: it['cropBytes'],
              maskObjectBytes: it['maskObjBytes'],
              selectedPixelsBytes: it['selectedPixBytes'],
              binaryMaskBytes: it['binaryMaskBytes'],
            ))
        .toList();

    final keypointItems = (finalData['keypointItems'] as List)
        .map((kp) => KeypointItem(
              name: kp['name'],
              x: (kp['x'] as num).toDouble(),
              y: (kp['y'] as num).toDouble(),
              confidence: (kp['confidence'] as num).toDouble(),
              isVisible: kp['isVisible'] == true,
            ))
        .toList();

    final poseResult = PoseDetectionResult(
      visibleCount: finalData['visibleCount'] ?? 0,
      totalCount: 17,
      isQualityOk: finalData['isQualityOk'] == true,
      keypoints: keypointItems,
      skeletonVisualBytes: finalData['skeletonVisualBytes'],
    );

    final Uint8List emptyPng = Uint8List.fromList(
      img.encodePng(img.Image(width: 16, height: 16)),
    );

    final primaryItem = detectedItems.isNotEmpty
        ? detectedItems.firstWhere(
            (it) =>
                it.item.toLowerCase() == 'baju' ||
                it.item.toLowerCase() == 'outer' ||
                it.item.toLowerCase() == 'kerudung',
            orElse: () => detectedItems.first,
          )
        : OutfitItemDetection(
            item: 'Outfit',
            colorName: 'Hitam',
            hex: '#1A171A',
            rgb: [26, 23, 26],
            hsv: [0, 0, 10],
            confidence: 0.5,
            pixelCount: 0,
            cropImageBytes: emptyPng,
            maskObjectBytes: emptyPng,
            selectedPixelsBytes: emptyPng,
            binaryMaskBytes: emptyPng,
          );

    final primaryLab = ColabColorExtractor.rgbToLab(
      primaryItem.rgb[0],
      primaryItem.rgb[1],
      primaryItem.rgb[2],
    );

    stopwatch.stop();
    debugPrint(
        '[VisionService] Selesai (${stopwatch.elapsedMilliseconds} ms) | gender=$effectiveGender age=$age -> ${estimatedHeight}cm | items=${detectedItems.map((e) => e.item).toList()}');

    return DetectionResult(
      name: primaryItem.colorName,
      hex: primaryItem.hex,
      rgb: primaryItem.rgb,
      hsv: primaryItem.hsv,
      lab: primaryLab,
      deltaE: (finalData['primaryDeltaE'] as num?)?.toDouble() ?? 8.0,
      processingSteps: processingSteps,
      segmentationMasks: segmentationMasks,
      detectedItems: detectedItems,
      estimatedHeightCm: estimatedHeight,
      poseResult: poseResult,
      annotatedImageBytes: annotatedFinalBytes,
      fileName: fileName,
      fileSizeBytes: imageBytes.length,
      width: origW,
      height: origH,
      source: source,
      originalBytes: imageBytes,
    );
  }

  static Map<String, dynamic> _buildLetterboxPack(
      img.Image workImg, List<int> inShape) {
    final bool isNchw = inShape[1] == 3;
    final int targetH = isNchw ? inShape[2] : inShape[1];
    final int targetW = isNchw ? inShape[3] : inShape[2];
    final int targetSize = targetW;

    final int W = workImg.width;
    final int H = workImg.height;
    final double scale = min(targetW / W, targetH / H);
    final int newW = (W * scale).round();
    final int newH = (H * scale).round();
    final int padX = (targetW - newW) ~/ 2;
    final int padY = (targetH - newH) ~/ 2;

    final img.Image resized =
        img.copyResize(workImg, width: newW, height: newH);
    final img.Image canvas = img.Image(width: targetW, height: targetH);
    img.fill(canvas, color: img.ColorRgb8(114, 114, 114));
    img.compositeImage(canvas, resized, dstX: padX, dstY: padY);

    final Float32List floatInput = Float32List(1 * 3 * targetH * targetW);
    int idx = 0;
    if (!isNchw) {
      for (int y = 0; y < targetH; y++) {
        for (int x = 0; x < targetW; x++) {
          final p = canvas.getPixel(x, y);
          floatInput[idx++] = p.r / 255.0;
          floatInput[idx++] = p.g / 255.0;
          floatInput[idx++] = p.b / 255.0;
        }
      }
    } else {
      final int plane = targetH * targetW;
      for (int y = 0; y < targetH; y++) {
        for (int x = 0; x < targetW; x++) {
          final p = canvas.getPixel(x, y);
          final int pos = y * targetW + x;
          floatInput[pos] = p.r / 255.0;
          floatInput[plane + pos] = p.g / 255.0;
          floatInput[2 * plane + pos] = p.b / 255.0;
        }
      }
    }

    return {
      'tensorBytes': floatInput.buffer.asUint8List(),
      'inShape': inShape,
      'targetSize': targetSize,
      'scale': scale,
      'padX': padX,
      'padY': padY,
    };
  }

  static Map<String, dynamic> _prepareWorkImage(Map<String, dynamic> args) {
    final Uint8List bytes = args['imageBytes'];
    final List<dynamic>? roi = args['roi'];
    final List<int> fInShape = List<int>.from(args['fInShape']);
    final List<int> hInShape = List<int>.from(args['hInShape']);
    final List<int> pInShape = List<int>.from(args['pInShape']);

    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) throw Exception('Foto tidak dapat dibaca.');
    decoded = img.bakeOrientation(decoded);

    final int origW = decoded.width;
    final int origH = decoded.height;

    const int maxSide = 640;
    img.Image fullImg = decoded;
    if (fullImg.width > maxSide || fullImg.height > maxSide) {
      fullImg = fullImg.width >= fullImg.height
          ? img.copyResize(fullImg, width: maxSide)
          : img.copyResize(fullImg, height: maxSide);
    }
    final int fullW = fullImg.width;
    final int fullH = fullImg.height;

    img.Image workImg = decoded;
    int rx = 0, ry = 0;
    if (roi != null) {
      rx = (roi[0] * origW).clamp(0, origW - 1).toInt();
      ry = (roi[1] * origH).clamp(0, origH - 1).toInt();
      final rw = (roi[2] * origW).clamp(10, origW - rx).toInt();
      final rh = (roi[3] * origH).clamp(10, origH - ry).toInt();
      workImg = img.copyCrop(decoded, x: rx, y: ry, width: rw, height: rh);
    }

    final int preResizeW = workImg.width;
    if (workImg.width > maxSide || workImg.height > maxSide) {
      workImg = workImg.width >= workImg.height
          ? img.copyResize(workImg, width: maxSide)
          : img.copyResize(workImg, height: maxSide);
    }

    final int W = workImg.width;
    final int H = workImg.height;

    final double origToFull = fullW / origW;
    final double fullCropX = rx * origToFull;
    final double fullCropY = ry * origToFull;
    final double cropToWork = W / preResizeW;
    final double fullToWorkScale = cropToWork / origToFull;

    return {
      'W': W,
      'H': H,
      'fullW': fullW,
      'fullH': fullH,
      'origW': origW,
      'origH': origH,
      'cropOffset': [fullCropX, fullCropY, fullToWorkScale],
      'workRgbBytes': Uint8List.fromList(img.encodePng(workImg)),
      'fashionPack': _buildLetterboxPack(workImg, fInShape),
      'hijabPack': _buildLetterboxPack(workImg, hInShape),
      'poseFullPack': _buildLetterboxPack(fullImg, pInShape),
    };
  }

  static Map<String, dynamic> _runSegInference({
    required Interpreter interpreter,
    required Map<String, dynamic> prepPack,
    required int numClasses,
  }) {
    final List<int> inShape = List<int>.from(prepPack['inShape']);
    final Float32List inputFloat =
        (prepPack['tensorBytes'] as Uint8List).buffer.asFloat32List();
    final inputTensor = inputFloat.reshape(inShape);

    final out0Shape = interpreter.getOutputTensor(0).shape;
    final out1Shape = interpreter.getOutputTensor(1).shape;

    final out0 = List.generate(
      out0Shape[0],
      (_) => List.generate(
        out0Shape[1],
        (_) => List<double>.filled(out0Shape[2], 0.0),
      ),
    );
    final out1 = List.generate(
      out1Shape[0],
      (_) => List.generate(
        out1Shape[1],
        (_) => List.generate(
          out1Shape[2],
          (_) => List<double>.filled(out1Shape[3], 0.0),
        ),
      ),
    );

    interpreter.runForMultipleInputs([inputTensor], {0: out0, 1: out1});

    final bool out0Transposed = out0Shape[1] > out0Shape[2];
    final int numAnchors = out0Transposed ? out0Shape[1] : out0Shape[2];
    final List<dynamic> rawDetections = [];

    double getOut0(int ch, int anchor) =>
        out0Transposed ? out0[0][anchor][ch] : out0[0][ch][anchor];

    for (int a = 0; a < numAnchors; a++) {
      double maxScore = 0.0;
      int bestClass = 0;
      for (int c = 0; c < numClasses; c++) {
        final double s = getOut0(4 + c, a);
        if (s > maxScore) {
          maxScore = s;
          bestClass = c;
        }
      }
      if (maxScore < 0.16) continue;

      final double cx = getOut0(0, a);
      final double cy = getOut0(1, a);
      final double bw = getOut0(2, a);
      final double bh = getOut0(3, a);

      final List<double> maskCoeffs = List<double>.generate(
        32,
        (m) => getOut0(4 + numClasses + m, a),
      );

      rawDetections.add({
        'classId': bestClass,
        'conf': maxScore,
        'box': [cx - bw / 2, cy - bh / 2, cx + bw / 2, cy + bh / 2],
        'coeffs': maskCoeffs,
      });
    }

    rawDetections
        .sort((a, b) => (b['conf'] as double).compareTo(a['conf'] as double));
    final List<dynamic> kept = [];
    for (final cand in rawDetections) {
      bool suppress = false;
      for (final k in kept) {
        if (cand['classId'] == k['classId'] &&
            _boxIoU(cand['box'], k['box']) > 0.45) {
          suppress = true;
          break;
        }
      }
      if (!suppress) kept.add(cand);
    }

    final bool channelLast = out1Shape[3] == 32;
    final int protoSize = channelLast ? out1Shape[1] : out1Shape[2];

    return {
      'detections': kept,
      'protos': out1[0],
      'protosChannelLast': channelLast,
      'protoSize': protoSize,
    };
  }

  static Map<String, dynamic> _runPoseInference({
    required Interpreter interpreter,
    required Map<String, dynamic> prepPack,
    required int workW,
    required int workH,
  }) {
    final List<int> inShape = List<int>.from(prepPack['inShape']);
    final double targetSize = (prepPack['targetSize'] as num).toDouble();
    final double scale = (prepPack['scale'] as num).toDouble();
    final int padX = prepPack['padX'];
    final int padY = prepPack['padY'];

    final Float32List inputFloat =
        (prepPack['tensorBytes'] as Uint8List).buffer.asFloat32List();
    final inputTensor = inputFloat.reshape(inShape);

    final outShape = interpreter.getOutputTensor(0).shape;
    final out0 = List.generate(
      outShape[0],
      (_) => List.generate(
        outShape[1],
        (_) => List<double>.filled(outShape[2], 0.0),
      ),
    );

    interpreter.run(inputTensor, out0);

    final bool outTransposed = outShape[1] > outShape[2];
    final int numAnchors = outTransposed ? outShape[1] : outShape[2];
    double getOut0(int ch, int anchor) =>
        outTransposed ? out0[0][anchor][ch] : out0[0][ch][anchor];

    double bestArea = -1.0;
    int bestAnchor = -1;

    for (int a = 0; a < numAnchors; a++) {
      final double conf = getOut0(4, a);
      if (conf < 0.25) continue;
      final double bw = getOut0(2, a);
      final double bh = getOut0(3, a);
      final double area = bw * bh;
      if (area > bestArea) {
        bestArea = area;
        bestAnchor = a;
      }
    }

    List<double> personBox = [
      workW * 0.2,
      workH * 0.08,
      workW * 0.8,
      workH * 0.94
    ];
    final List<List<double>> keypoints17 = [];

    if (bestAnchor != -1) {
      final double cx = getOut0(0, bestAnchor);
      final double cy = getOut0(1, bestAnchor);
      final double bw = getOut0(2, bestAnchor);
      final double bh = getOut0(3, bestAnchor);

      final double normFactor = (cx <= 1.5 && bw <= 1.5) ? targetSize : 1.0;
      final double x1 =
          (((cx - bw / 2) * normFactor - padX) / scale).clamp(0.0, workW - 1.0);
      final double y1 =
          (((cy - bh / 2) * normFactor - padY) / scale).clamp(0.0, workH - 1.0);
      final double x2 = (((cx + bw / 2) * normFactor - padX) / scale)
          .clamp(1.0, workW.toDouble());
      final double y2 = (((cy + bh / 2) * normFactor - padY) / scale)
          .clamp(1.0, workH.toDouble());
      personBox = [x1, y1, x2, y2];

      for (int k = 0; k < 17; k++) {
        final double rawKx = getOut0(5 + k * 3, bestAnchor) * normFactor;
        final double rawKy = getOut0(5 + k * 3 + 1, bestAnchor) * normFactor;
        final double kConf = getOut0(5 + k * 3 + 2, bestAnchor);

        final double kx = ((rawKx - padX) / scale).clamp(0.0, workW - 1.0);
        final double ky = ((rawKy - padY) / scale).clamp(0.0, workH - 1.0);
        keypoints17.add([kx, ky, kConf]);
      }
    } else {
      for (int k = 0; k < 17; k++) {
        keypoints17.add([0.0, 0.0, 0.0]);
      }
    }

    return {
      'personBox': personBox,
      'keypoints17': keypoints17,
    };
  }

  static List<bool> _erodeMask(List<bool> mask, int W, int H, int iterations) {
    List<bool> curr = List<bool>.from(mask);
    for (int it = 0; it < iterations; it++) {
      final next = List<bool>.filled(W * H, false);
      for (int y = 1; y < H - 1; y++) {
        for (int x = 1; x < W - 1; x++) {
          final int idx = y * W + x;
          if (curr[idx] &&
              curr[idx - 1] &&
              curr[idx + 1] &&
              curr[idx - W] &&
              curr[idx + W]) {
            next[idx] = true;
          }
        }
      }
      if (next.where((v) => v).length < 25) break;
      curr = next;
    }
    return curr;
  }

  static bool _isLikelySkin(int r, int g, int b) {
    final double y = 0.299 * r + 0.587 * g + 0.114 * b;
    final double cb = 128.0 - 0.168736 * r - 0.331264 * g + 0.5 * b;
    final double cr = 128.0 + 0.5 * r - 0.418688 * g - 0.081312 * b;
    return y > 65 &&
        cr >= 133 &&
        cr <= 173 &&
        cb >= 77 &&
        cb <= 127 &&
        r > g &&
        g > b &&
        (r - g) >= 10;
  }

  static Map<String, dynamic> _postProcessPipeline(Map<String, dynamic> args) {
    final img.Image originalBgr = img.decodePng(args['workRgbBytes'])!;
    final int W = args['W'];
    final int H = args['H'];
    final Map<String, dynamic> fMeta = args['fPackMeta'];
    final Map<String, dynamic> hMeta = args['hPackMeta'];
    final Map<String, dynamic> fashionRaw = args['fashionRaw'];
    final Map<String, dynamic> hijabRaw = args['hijabRaw'];
    final Map<String, dynamic>? cssLookup = args['cssLookup'];

    Map<String, dynamic> makeThumb(String label, String subtitle, img.Image im) {
      final t = img.copyResize(im, width: 140);
      return {
        'label': label,
        'subtitle': subtitle,
        'bytes': Uint8List.fromList(img.encodePng(t)),
      };
    }

    final stageResize = img.Image.from(originalBgr);
    final stageDenoise = _applyMedianFilter(stageResize);
    final stageFilter =
        img.gaussianBlur(img.Image.from(stageDenoise), radius: 1);
    final stageSharpen = _applySharpening(stageFilter);

    final processingSteps = [
      makeThumb('1. Asli', '(Original)', originalBgr),
      makeThumb('2. Resize', '(Ubah Ukuran)', stageResize),
      makeThumb('3. Denoise', '(Reduksi Noise)', stageDenoise),
      makeThumb('4. Filtering', '(Penyaringan)', stageFilter),
      makeThumb('5. Sharpen', '(Penajaman)', stageSharpen),
    ];

    List<bool> decodeInstanceMask(
      Map<String, dynamic> det,
      List protos,
      bool channelLast,
      int protoSize,
      Map<String, dynamic> packMeta, {
      double maskThreshold = 0.52,
    }) {
      final double targetSize = (packMeta['targetSize'] as num).toDouble();
      final double scale = (packMeta['scale'] as num).toDouble();
      final int padX = packMeta['padX'];
      final int padY = packMeta['padY'];
      final double stride = targetSize / protoSize;

      final List<double> coeffs = List<double>.from(det['coeffs']);
      final List<double> box = List<double>.from(det['box']);
      final double norm = (box[2] <= 1.5 && box[3] <= 1.5) ? targetSize : 1.0;

      final int mx1 = ((box[0] * norm) / stride).floor().clamp(0, protoSize - 1);
      final int my1 = ((box[1] * norm) / stride).floor().clamp(0, protoSize - 1);
      final int mx2 = ((box[2] * norm) / stride).ceil().clamp(0, protoSize - 1);
      final int my2 = ((box[3] * norm) / stride).ceil().clamp(0, protoSize - 1);

      final maskProto = List<double>.filled(protoSize * protoSize, 0.0);
      for (int my = my1; my <= my2; my++) {
        for (int mx = mx1; mx <= mx2; mx++) {
          double sum = 0.0;
          for (int c = 0; c < 32; c++) {
            final double pVal = channelLast
                ? (protos[my][mx][c] as num).toDouble()
                : (protos[c][my][mx] as num).toDouble();
            sum += coeffs[c] * pVal;
          }
          maskProto[my * protoSize + mx] = 1.0 / (1.0 + exp(-sum));
        }
      }

      final fullMask = List<bool>.filled(W * H, false);
      for (int y = 0; y < H; y++) {
        final double yIn = y * scale + padY;
        final int my = (yIn / stride).round().clamp(0, protoSize - 1);
        for (int x = 0; x < W; x++) {
          final double xIn = x * scale + padX;
          final int mx = (xIn / stride).round().clamp(0, protoSize - 1);
          if (maskProto[my * protoSize + mx] > maskThreshold) {
            fullMask[y * W + x] = true;
          }
        }
      }
      return fullMask;
    }

    // Ambang confidence ketat agar Outer tidak salah memicu pada baju/kaus polos
    const Map<String, double> classConf = {
      'baju': 0.16,
      'outer': 0.65,
      'vest': 0.40,
      'celana': 0.18,
      'rok': 0.18,
      'dress': 0.25,
      'sepatu': 0.20,
      'topi': 0.22,
    };

    final Map<String, Map<String, dynamic>> groupedItems = {};
    final int minArea = max(35, (0.0007 * W * H).toInt());

    for (final det in (fashionRaw['detections'] as List)) {
      final int cid = det['classId'];
      if (cid < 0 || cid >= _fashionClasses.length) continue;
      final String itemName = _fashionClasses[cid];
      if (itemName == 'kerudung') continue;
      final double conf = det['conf'];
      if (conf < (classConf[itemName] ?? 0.20)) continue;

      List<bool> mask = decodeInstanceMask(
        det,
        fashionRaw['protos'],
        fashionRaw['protosChannelLast'],
        fashionRaw['protoSize'],
        fMeta,
        maskThreshold: itemName == 'sepatu' ? 0.65 : 0.52,
      );

      // Erosi morfologi 3 iterasi pada sepatu agar tepi background/lantai terbuang
      if (itemName == 'sepatu') {
        mask = _erodeMask(mask, W, H, 3);
      }

      final int area = mask.where((v) => v).length;
      if (area < minArea) continue;

      if (!groupedItems.containsKey(itemName)) {
        groupedItems[itemName] = {
          'item': itemName,
          'mask': mask,
          'confidence': conf,
        };
      } else {
        final existingMask = groupedItems[itemName]!['mask'] as List<bool>;
        for (int i = 0; i < W * H; i++) {
          existingMask[i] = existingMask[i] || mask[i];
        }
        groupedItems[itemName]!['confidence'] =
            max(groupedItems[itemName]!['confidence'] as double, conf);
      }
    }

    int? upperY1, upperY2;
    for (final k in ['baju', 'outer', 'vest', 'dress']) {
      if (groupedItems.containsKey(k)) {
        final bb = _computeMaskBbox(groupedItems[k]!['mask'], W, H);
        if (bb != null) {
          upperY1 = upperY1 == null ? bb[1] : min(upperY1, bb[1]);
          upperY2 = upperY2 == null ? bb[3] : max(upperY2, bb[3]);
        }
      }
    }

    final hijabMaskFull = List<bool>.filled(W * H, false);
    double hijabBestConf = 0.0;

    for (final hDet in (hijabRaw['detections'] as List)) {
      final double hConf = hDet['conf'];
      if (hConf < 0.22) continue;
      final hMask = decodeInstanceMask(
        hDet,
        hijabRaw['protos'],
        hijabRaw['protosChannelLast'],
        hijabRaw['protoSize'],
        hMeta,
        maskThreshold: 0.52,
      );
      final int areaH = hMask.where((v) => v).length;
      if (areaH < max(60, (0.0005 * W * H).toInt())) continue;

      bool validHijab = true;
      if (groupedItems.containsKey('topi') &&
          upperY1 != null &&
          upperY2 != null) {
        final int upperH = max(1, upperY2 - upperY1);
        final int strictBottom = upperY1 + max(22, (0.22 * upperH).toInt());
        int drapePixels = 0;
        for (int y = strictBottom; y < H; y++) {
          for (int x = 0; x < W; x++) {
            if (hMask[y * W + x]) drapePixels++;
          }
        }
        if (drapePixels < max(80, (0.04 * areaH).toInt())) {
          validHijab = false;
        }
      }

      if (validHijab) {
        for (int i = 0; i < W * H; i++) {
          hijabMaskFull[i] = hijabMaskFull[i] || hMask[i];
        }
        hijabBestConf = max(hijabBestConf, hConf);
      }
    }

    if (hijabBestConf > 0.0) {
      for (final up in ['baju', 'outer', 'vest']) {
        if (groupedItems.containsKey(up)) {
          final m = groupedItems[up]!['mask'] as List<bool>;
          for (int i = 0; i < W * H; i++) {
            if (hijabMaskFull[i]) m[i] = false;
          }
        }
      }
      groupedItems.remove('topi');
      groupedItems['kerudung'] = {
        'item': 'kerudung',
        'mask': hijabMaskFull,
        'confidence': hijabBestConf,
      };
    }

    final List<List<double>> kps17 = (args['keypointsWork'] as List)
        .map((e) => List<double>.from(e))
        .toList();

    if (groupedItems.containsKey('rok') && !groupedItems.containsKey('celana')) {
      final rokRec = groupedItems['rok']!;
      final List<bool> rokMask = rokRec['mask'];
      final bool hasTwoLegs =
          _detectTwoLegGap(rokMask, W, H) || _detectTwoLegPose(rokMask, W, H, kps17);
      if (hasTwoLegs) {
        groupedItems.remove('rok');
        groupedItems['celana'] = {
          'item': 'celana',
          'mask': rokMask,
          'confidence': rokRec['confidence'],
        };
      }
    }

    double maskIoU(List<bool> m1, List<bool> m2) {
      int inter = 0, union = 0;
      for (int i = 0; i < m1.length; i++) {
        if (m1[i] && m2[i]) inter++;
        if (m1[i] || m2[i]) union++;
      }
      return union == 0 ? 0.0 : inter / union;
    }

    // Hapus Outer palsu jika bertumpuk dengan Baju pada area yang sama
    if (groupedItems.containsKey('baju') && groupedItems.containsKey('outer')) {
      final bRec = groupedItems['baju']!;
      final oRec = groupedItems['outer']!;
      if (maskIoU(bRec['mask'], oRec['mask']) > 0.45) {
        if ((oRec['confidence'] as double) > 0.78 &&
            (oRec['confidence'] as double) > (bRec['confidence'] as double) + 0.25) {
          groupedItems.remove('baju');
        } else {
          groupedItems.remove('outer');
        }
      }
    }

    // Hapus Dress palsu jika sudah ada Baju/Outer atau Celana/Rok
    if (groupedItems.containsKey('dress')) {
      final dMask = groupedItems['dress']!['mask'] as List<bool>;
      final dConf = groupedItems['dress']!['confidence'] as double;
      bool hasTop =
          groupedItems.containsKey('baju') || groupedItems.containsKey('outer');
      bool hasBottom =
          groupedItems.containsKey('celana') || groupedItems.containsKey('rok');
      if (hasTop && hasBottom) {
        groupedItems.remove('dress');
      } else {
        for (final other in ['baju', 'outer', 'celana', 'rok']) {
          if (groupedItems.containsKey(other)) {
            final oMask = groupedItems[other]!['mask'] as List<bool>;
            final oConf = groupedItems[other]!['confidence'] as double;
            if (maskIoU(dMask, oMask) > 0.40 && oConf >= dConf - 0.10) {
              groupedItems.remove('dress');
              break;
            }
          }
        }
      }
    }

    final annotatedBase = img.Image.from(originalBgr);
    final List<dynamic> segmentationMasks = [];
    final List<dynamic> detectedItems = [];
    double primaryDeltaE = 8.0;

    final Map<String, img.ColorRgb8> boxColors = {
      'kerudung': img.ColorRgb8(220, 40, 210),
      'baju': img.ColorRgb8(255, 145, 35),
      'outer': img.ColorRgb8(0, 190, 255),
      'vest': img.ColorRgb8(255, 190, 30),
      'celana': img.ColorRgb8(40, 210, 70),
      'rok': img.ColorRgb8(40, 210, 70),
      'dress': img.ColorRgb8(180, 90, 230),
      'topi': img.ColorRgb8(0, 220, 220),
      'sepatu': img.ColorRgb8(230, 80, 230),
    };

    final sortedKeys = groupedItems.keys.toList()
      ..sort((a, b) => a == 'kerudung' ? -1 : 1);

    for (final key in sortedKeys) {
      final rec = groupedItems[key]!;
      final List<bool> mask = rec['mask'];
      final bbox = _computeMaskBbox(mask, W, H);
      if (bbox == null) continue;

      final int x1 = bbox[0], y1 = bbox[1], x2 = bbox[2], y2 = bbox[3];
      final int cropW = max(8, x2 - x1 + 1);
      final int cropH = max(8, y2 - y1 + 1);

      final cropImg =
          img.copyCrop(originalBgr, x: x1, y: y1, width: cropW, height: cropH);
      final maskObjImg = img.Image(width: cropW, height: cropH);
      final selectedPixImg = img.Image(width: cropW, height: cropH);
      final binaryMaskImg = img.Image(width: cropW, height: cropH);
      img.fill(maskObjImg, color: img.ColorRgb8(28, 28, 28));
      img.fill(selectedPixImg, color: img.ColorRgb8(28, 28, 28));
      img.fill(binaryMaskImg, color: img.ColorRgb8(0, 0, 0));

      final List<List<int>> maskRgbPixels = [];
      final List<List<int>> maskCoords = [];
      final List<List<int>> fallbackRgbPixels = [];
      final List<List<int>> fallbackCoords = [];

      for (int cy = 0; cy < cropH; cy++) {
        for (int cx = 0; cx < cropW; cx++) {
          final int gx = x1 + cx;
          final int gy = y1 + cy;
          if (mask[gy * W + gx]) {
            final p = cropImg.getPixel(cx, cy);
            final r = p.r.toInt(), g = p.g.toInt(), b = p.b.toInt();

            fallbackRgbPixels.add([r, g, b]);
            fallbackCoords.add([cx, cy]);

            // Khusus sepatu: buang piksel kulit kaki & 20% area atas (pergelangan kaki/kaos kaki)
            bool skipPixel = false;
            if (key == 'sepatu') {
              if (cy < (cropH * 0.20) || _isLikelySkin(r, g, b)) {
                skipPixel = true;
              }
            }

            if (!skipPixel) {
              maskRgbPixels.add([r, g, b]);
              maskCoords.add([cx, cy]);
              maskObjImg.setPixelRgb(
                cx,
                cy,
                (r * 0.55 + 230 * 0.45).toInt(),
                (g * 0.55 + 200 * 0.45).toInt(),
                (b * 0.55 + 20 * 0.45).toInt(),
              );
              selectedPixImg.setPixelRgb(
                  cx, cy, (r * 0.5).toInt(), (g * 0.5).toInt(), (b * 0.5).toInt());
              binaryMaskImg.setPixelRgb(cx, cy, 255, 255, 255);
            } else {
              mask[gy * W + gx] = false;
            }
          }
        }
      }

      final activePixels =
          maskRgbPixels.length >= 15 ? maskRgbPixels : fallbackRgbPixels;
      final activeCoords =
          maskRgbPixels.length >= 15 ? maskCoords : fallbackCoords;

      if (activePixels.length < 15) continue;

      final colorData = _extractDominantColorKMeans(
        activePixels,
        activeCoords,
        selectedPixImg,
        cssLookup,
      );

      if (key == 'baju' || key == 'outer' || key == 'kerudung') {
        primaryDeltaE = colorData['deltaE'] ?? 8.0;
      }

      final col = boxColors[key] ?? img.ColorRgb8(40, 210, 70);
      _drawMaskContourAndBox(
        canvas: annotatedBase,
        mask: mask,
        W: W,
        H: H,
        bbox: bbox,
        color: col,
        labelText:
            '${_capitalize(key)}: ${colorData['display_name']} (${(rec['confidence'] as double).toStringAsFixed(2)})',
      );

      final thumbSeg = img.copyResize(binaryMaskImg, width: 120, height: 120);
      segmentationMasks.add({
        'label': _capitalize(key),
        'bytes': Uint8List.fromList(img.encodePng(thumbSeg)),
      });

      detectedItems.add({
        'item': _capitalize(key),
        'colorName': colorData['display_name'],
        'hex': colorData['hex'],
        'rgb': colorData['rgb'],
        'hsv': colorData['hsv'],
        'confidence': rec['confidence'],
        'pixelCount': activePixels.length,
        'cropBytes': Uint8List.fromList(
            img.encodePng(img.copyResize(cropImg, width: 130))),
        'maskObjBytes': Uint8List.fromList(
            img.encodePng(img.copyResize(maskObjImg, width: 130))),
        'selectedPixBytes': Uint8List.fromList(
            img.encodePng(img.copyResize(selectedPixImg, width: 130))),
        'binaryMaskBytes': Uint8List.fromList(
            img.encodePng(img.copyResize(binaryMaskImg, width: 130))),
      });
    }

    final skeletonImg = _drawPoseOverlayOnImage(originalBgr, kps17);

    int visibleCount = 0;
    final List<dynamic> keypointItems = [];
    const kpLabelsIndo = [
      'Hidung', 'Mata Kiri', 'Mata Kanan', 'Telinga Kiri', 'Telinga Kanan',
      'Bahu Kiri', 'Bahu Kanan', 'Siku Kiri', 'Siku Kanan',
      'Pergelangan Kiri', 'Pergelangan Kanan', 'Pinggul Kiri', 'Pinggul Kanan',
      'Lutut Kiri', 'Lutut Kanan', 'Pergelangan Kaki Kiri', 'Pergelangan Kaki Kanan',
    ];

    for (int k = 0; k < 17; k++) {
      final bool isVis = kps17[k][2] >= 0.20 && kps17[k][1] > 0;
      if (isVis) visibleCount++;
      keypointItems.add({
        'name': kpLabelsIndo[k],
        'x': kps17[k][0],
        'y': kps17[k][1],
        'confidence': kps17[k][2],
        'isVisible': isVis,
      });
    }

    final bool headOk = keypointItems[0]['isVisible'] ||
        keypointItems[1]['isVisible'] ||
        keypointItems[2]['isVisible'];
    final int kneesOk = (keypointItems[13]['isVisible'] ? 1 : 0) +
        (keypointItems[14]['isVisible'] ? 1 : 0);
    final int anklesOk = (keypointItems[15]['isVisible'] ? 1 : 0) +
        (keypointItems[16]['isVisible'] ? 1 : 0);
    final bool qualityOk =
        headOk && kneesOk >= 1 && anklesOk >= 1 && visibleCount >= 8;

    return {
      'processingSteps': processingSteps,
      'segmentationMasks': segmentationMasks,
      'detectedItems': detectedItems,
      'primaryDeltaE': primaryDeltaE,
      'visibleCount': visibleCount,
      'isQualityOk': qualityOk,
      'keypointItems': keypointItems,
      'skeletonVisualBytes': Uint8List.fromList(img.encodePng(skeletonImg)),
      'annotatedBasePng': Uint8List.fromList(img.encodePng(annotatedBase)),
    };
  }

  static Uint8List _renderFinalWithHeight(Map<String, dynamic> args) {
    final img.Image canvas = img.decodePng(args['annotatedBasePng'])!;
    final double heightCm = args['heightCm'];

    const int boxW = 148;
    const int boxH = 44;
    final int x1 = max(8, canvas.width - boxW - 10);
    const int y1 = 10;
    final int x2 = min(canvas.width - 1, x1 + boxW);
    const int y2 = y1 + boxH;

    for (int y = y1; y <= y2; y++) {
      for (int x = x1; x <= x2; x++) {
        final p = canvas.getPixel(x, y);
        canvas.setPixelRgb(
          x,
          y,
          (p.r * 0.28 + 45 * 0.72).toInt(),
          (p.g * 0.28 + 45 * 0.72).toInt(),
          (p.b * 0.28 + 45 * 0.72).toInt(),
        );
      }
    }
    img.drawRect(canvas,
        x1: x1,
        y1: y1,
        x2: x2,
        y2: y2,
        color: img.ColorRgb8(160, 145, 130));
    img.drawString(canvas, 'Estimasi tinggi',
        font: img.arial14,
        x: x1 + 8,
        y: y1 + 5,
        color: img.ColorRgb8(230, 230, 230));
    img.drawString(canvas, '${heightCm.toStringAsFixed(1)} cm',
        font: img.arial24,
        x: x1 + 8,
        y: y1 + 20,
        color: img.ColorRgb8(255, 255, 255));

    return Uint8List.fromList(img.encodePng(canvas));
  }

  static bool _detectTwoLegGap(List<bool> mask, int W, int H) {
    final bbox = _computeMaskBbox(mask, W, H);
    if (bbox == null) return false;
    final int xMin = bbox[0], yMin = bbox[1], xMax = bbox[2], yMax = bbox[3];
    final int boxW = max(1, xMax - xMin + 1);
    final int boxH = max(1, yMax - yMin + 1);
    final int center = boxW ~/ 2;
    final int yStart = yMin + (0.48 * boxH).toInt();
    final int yStop = yMin + (0.98 * boxH).toInt();
    final int step = max(1, (0.008 * boxH).toInt());

    int checked = 0;
    int twoLegRows = 0;
    for (int y = yStart; y < yStop; y += step) {
      checked++;
      bool hasLeft = false;
      bool hasRight = false;
      int leftEnd = -1;
      int rightStart = boxW + 1;
      for (int dx = 0; dx < center; dx++) {
        if (mask[y * W + (xMin + dx)]) {
          hasLeft = true;
          leftEnd = dx;
        }
      }
      for (int dx = center; dx < boxW; dx++) {
        if (mask[y * W + (xMin + dx)]) {
          if (!hasRight) rightStart = dx;
          hasRight = true;
        }
      }
      if (hasLeft && hasRight && (rightStart - leftEnd) >= max(2, (0.015 * boxW).toInt())) {
        twoLegRows++;
      }
    }
    return twoLegRows >= 3 && (twoLegRows / max(1, checked)) >= 0.08;
  }

  static bool _detectTwoLegPose(
      List<bool> mask, int W, int H, List<List<double>> kps) {
    if (kps.length < 17) return false;
    if (kps[13][2] < 0.20 ||
        kps[14][2] < 0.20 ||
        kps[15][2] < 0.20 ||
        kps[16][2] < 0.20) {
      return false;
    }
    int positive = 0;
    for (final t in [0.25, 0.50, 0.75]) {
      final lx = kps[13][0] * (1 - t) + kps[15][0] * t;
      final ly = kps[13][1] * (1 - t) + kps[15][1] * t;
      final rx = kps[14][0] * (1 - t) + kps[16][0] * t;
      final ry = kps[14][1] * (1 - t) + kps[16][1] * t;
      if ((lx - rx).abs() < 8) continue;
      final mx = ((lx + rx) / 2).round().clamp(0, W - 1);
      final my = ((ly + ry) / 2).round().clamp(0, H - 1);
      final lCovered = mask[ly.round().clamp(0, H - 1) * W + lx.round().clamp(0, W - 1)];
      final rCovered = mask[ry.round().clamp(0, H - 1) * W + rx.round().clamp(0, W - 1)];
      final midEmpty = !mask[my * W + mx];
      if (lCovered && rCovered && midEmpty) positive++;
    }
    return positive >= 2;
  }

  static double _boxIoU(List<dynamic> a, List<dynamic> b) {
    final double x1 = max(a[0], b[0]);
    final double y1 = max(a[1], b[1]);
    final double x2 = min(a[2], b[2]);
    final double y2 = min(a[3], b[3]);
    final double inter = max(0.0, x2 - x1) * max(0.0, y2 - y1);
    final double areaA = max(0.0, a[2] - a[0]) * max(0.0, a[3] - a[1]);
    final double areaB = max(0.0, b[2] - b[0]) * max(0.0, b[3] - b[1]);
    return inter / max(1e-6, areaA + areaB - inter);
  }

  static List<int>? _computeMaskBbox(List<bool> mask, int W, int H) {
    int minX = W, minY = H, maxX = -1, maxY = -1;
    for (int y = 0; y < H; y++) {
      for (int x = 0; x < W; x++) {
        if (mask[y * W + x]) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    return maxX >= minX ? [minX, minY, maxX, maxY] : null;
  }

  static void _drawMaskContourAndBox({
    required img.Image canvas,
    required List<bool> mask,
    required int W,
    required int H,
    required List<int> bbox,
    required img.ColorRgb8 color,
    required String labelText,
  }) {
    final int x1 = bbox[0], y1 = bbox[1], x2 = bbox[2], y2 = bbox[3];

    for (int y = max(1, y1); y <= min(H - 2, y2); y++) {
      for (int x = max(1, x1); x <= min(W - 2, x2); x++) {
        if (mask[y * W + x]) {
          final bool isEdge = !mask[(y - 1) * W + x] ||
              !mask[(y + 1) * W + x] ||
              !mask[y * W + (x - 1)] ||
              !mask[y * W + (x + 1)];
          if (isEdge) {
            canvas.setPixel(x, y, color);
            canvas.setPixel(x + 1, y, color);
          }
        }
      }
    }

    img.drawRect(canvas,
        x1: x1, y1: y1, x2: x2, y2: y2, color: color, thickness: 2);

    final int labelW = min(W - 8, labelText.length * 7 + 10);
    const int labelH = 18;
    final int maxLeft = max(2, W - labelW - 2);
    final int lx1 = x1.clamp(2, maxLeft).toInt();
    final int ly1 = (y1 - labelH - 2 >= 2) ? (y1 - labelH - 2) : (y1 + 2);
    img.fillRect(canvas,
        x1: lx1,
        y1: ly1,
        x2: lx1 + labelW,
        y2: ly1 + labelH,
        color: img.ColorRgb8(35, 35, 39));
    img.drawRect(canvas,
        x1: lx1, y1: ly1, x2: lx1 + labelW, y2: ly1 + labelH, color: color);
    img.drawString(canvas, labelText,
        font: img.arial14,
        x: lx1 + 5,
        y: ly1 + 2,
        color: img.ColorRgb8(255, 255, 255));
  }

  static img.Image _drawPoseOverlayOnImage(
      img.Image src, List<List<double>> kps) {
    final out = img.Image.from(src);
    const edges = [
      [0, 1], [0, 2], [1, 3], [2, 4],
      [5, 6], [5, 7], [7, 9], [6, 8], [8, 10],
      [5, 11], [6, 12], [11, 12],
      [11, 13], [13, 15], [12, 14], [14, 16],
    ];

    for (final e in edges) {
      final a = kps[e[0]];
      final b = kps[e[1]];
      if (a[2] >= 0.20 && b[2] >= 0.20 && a[1] > 0 && b[1] > 0) {
        img.drawLine(
          out,
          x1: a[0].round(),
          y1: a[1].round(),
          x2: b[0].round(),
          y2: b[1].round(),
          color: img.ColorRgb8(0, 230, 118),
          thickness: 2,
        );
      }
    }

    for (final kp in kps) {
      if (kp[2] >= 0.20 && kp[1] > 0) {
        img.fillCircle(
          out,
          x: kp[0].round(),
          y: kp[1].round(),
          radius: 4,
          color: img.ColorRgb8(255, 87, 34),
        );
      }
    }
    return out;
  }

  static Map<String, dynamic> _extractDominantColorKMeans(
    List<List<int>> pixels,
    List<List<int>> coords,
    img.Image selectedPixImg,
    Map<String, dynamic>? cssLookup,
  ) {
    final int k = min(3, pixels.length);
    final rng = Random(42);
    List<List<double>> centers = List.generate(
      k,
      (i) => pixels[rng.nextInt(pixels.length)]
          .map((v) => v.toDouble())
          .toList(),
    );

    List<int> labels = List<int>.filled(pixels.length, 0);
    for (int iter = 0; iter < 6; iter++) {
      final sum = List.generate(k, (_) => [0.0, 0.0, 0.0]);
      final cnt = List<int>.filled(k, 0);
      for (int i = 0; i < pixels.length; i++) {
        double bestD = double.infinity;
        int bestC = 0;
        for (int c = 0; c < k; c++) {
          final dr = pixels[i][0] - centers[c][0];
          final dg = pixels[i][1] - centers[c][1];
          final db = pixels[i][2] - centers[c][2];
          final d = dr * dr + dg * dg + db * db;
          if (d < bestD) {
            bestD = d;
            bestC = c;
          }
        }
        labels[i] = bestC;
        sum[bestC][0] += pixels[i][0];
        sum[bestC][1] += pixels[i][1];
        sum[bestC][2] += pixels[i][2];
        cnt[bestC]++;
      }
      for (int c = 0; c < k; c++) {
        if (cnt[c] > 0) {
          centers[c] = [
            sum[c][0] / cnt[c],
            sum[c][1] / cnt[c],
            sum[c][2] / cnt[c]
          ];
        }
      }
    }

    final counts = List<int>.filled(k, 0);
    for (final l in labels) {
      counts[l]++;
    }
    int domCluster = 0;
    for (int c = 1; c < k; c++) {
      if (counts[c] > counts[domCluster]) domCluster = c;
    }

    final List<int> rList = [], gList = [], bList = [];
    for (int i = 0; i < pixels.length; i++) {
      if (labels[i] == domCluster) {
        rList.add(pixels[i][0]);
        gList.add(pixels[i][1]);
        bList.add(pixels[i][2]);
        selectedPixImg.setPixelRgb(coords[i][0], coords[i][1], 0, 230, 80);
      }
    }

    rList.sort();
    gList.sort();
    bList.sort();
    final mid = rList.length ~/ 2;
    final medR = rList[mid], medG = gList[mid], medB = bList[mid];

    final rf = medR / 255.0, gf = medG / 255.0, bf = medB / 255.0;
    final maxV = max(rf, max(gf, bf));
    final minV = min(rf, min(gf, bf));
    final delta = maxV - minV;

    double hDeg = 0.0;
    if (delta > 1e-5) {
      if (maxV == rf) {
        hDeg = 60.0 * (((gf - bf) / delta) % 6);
      } else if (maxV == gf) {
        hDeg = 60.0 * (((bf - rf) / delta) + 2);
      } else {
        hDeg = 60.0 * (((rf - gf) / delta) + 4);
      }
      if (hDeg < 0) hDeg += 360.0;
    }

    final openCvH = (hDeg / 2.0).clamp(0.0, 179.0);
    final openCvS = (maxV < 1e-5 ? 0.0 : (delta / maxV)) * 255.0;
    final openCvV = maxV * 255.0;

    final family = ColabColorExtractor.classifyColorFamilyHsv(
      h: openCvH,
      s: openCvS,
      v: openCvV,
      r: medR.toDouble(),
      g: medG.toDouble(),
      b: medB.toDouble(),
    );

    String cssName = 'unknown';
    double bestDist = 8.0;
    if (cssLookup != null && cssLookup.containsKey(family)) {
      final labMed = ColabColorExtractor.rgbToLab(medR, medG, medB);
      bestDist = double.infinity;
      for (final s in cssLookup[family]!) {
        final labS =
            (s['lab'] as List).map((e) => (e as num).toDouble()).toList();
        final d = ColabColorExtractor.deltaE(labMed, labS);
        if (d < bestDist) {
          bestDist = d;
          cssName = s['name'];
        }
      }
    }

    final displayName = ColabColorExtractor.describeColorVariant(
      family: family,
      cssName: cssName,
      hDeg: hDeg,
      sPct: openCvS / 255.0 * 100.0,
      vPct: openCvV / 255.0 * 100.0,
    );

    final hex = '#${medR.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${medG.toRadixString(16).padLeft(2, '0').toUpperCase()}'
        '${medB.toRadixString(16).padLeft(2, '0').toUpperCase()}';

    return {
      'display_name': _capitalize(displayName),
      'hex': hex,
      'rgb': [medR, medG, medB],
      'hsv': [
        double.parse(hDeg.toStringAsFixed(0)),
        double.parse((openCvS / 255.0 * 100.0).toStringAsFixed(0)),
        double.parse((openCvV / 255.0 * 100.0).toStringAsFixed(0)),
      ],
      'deltaE': bestDist,
    };
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static img.Image _applyMedianFilter(img.Image src) {
    final w = src.width, h = src.height;
    final out = img.Image(width: w, height: h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (x == 0 || x == w - 1 || y == 0 || y == h - 1) {
          out.setPixel(x, y, src.getPixel(x, y));
          continue;
        }
        final rL = <int>[], gL = <int>[], bL = <int>[];
        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            final p = src.getPixel(x + dx, y + dy);
            rL.add(p.r.toInt());
            gL.add(p.g.toInt());
            bL.add(p.b.toInt());
          }
        }
        rL.sort();
        gL.sort();
        bL.sort();
        out.setPixelRgb(x, y, rL[4], gL[4], bL[4]);
      }
    }
    return out;
  }

  static img.Image _applySharpening(img.Image src) {
    final blurred = img.gaussianBlur(img.Image.from(src), radius: 1);
    final w = src.width, h = src.height;
    final out = img.Image(width: w, height: h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final p = src.getPixel(x, y);
        final b = blurred.getPixel(x, y);
        out.setPixelRgb(
          x,
          y,
          (p.r * 1.15 - b.r * 0.15).clamp(0, 255).toInt(),
          (p.g * 1.15 - b.g * 0.15).clamp(0, 255).toInt(),
          (p.b * 1.15 - b.b * 0.15).clamp(0, 255).toInt(),
        );
      }
    }
    return out;
  }
}
