import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FaceMatchResult {
  final String nis;
  final double distance;

  const FaceMatchResult({required this.nis, required this.distance});
}

/// Layanan Face Recognition prototype.
///
/// Pendekatan yang aman & minim data:
/// - ML Kit hanya mendeteksi wajah + landmark DI PERANGKAT (tidak ada foto
///   yang dikirim/disimpan).
/// - Identitas direpresentasikan sebagai ~14 angka rasio jarak antar landmark
///   (skala-invariant) -- bukan citra, bukan data biometrik mentah.
/// - Vektor referensi disimpan lokal via SharedPreferences.
///
/// Catatan prototype: pencocokan geometris ini jauh lebih lemah dibanding
/// embedding neural (MobileFaceNet dsb.), tapi cukup untuk demonstrasi alur
/// enrol -> verifikasi tanpa menyimpan foto sama sekali.
class FaceService {
  FaceService._();

  static final FaceService instance = FaceService._();

  static const String _storageKey = 'attendify_face_data_v1';

  /// Jarak Euclidean maksimum untuk menganggap dua vektor identik orang.
  static const double matchThreshold = 0.24;

  /// Lebar bbox wajah minimal (rasio thd lebar frame) agar layak diproses.
  static const double minFaceWidthRatio = 0.22;

  final FaceDetector detector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: true,
      enableClassification: true,
      minFaceSize: 0.2,
    ),
  );

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _db async =>
      _prefs ??= await SharedPreferences.getInstance();

  // ================================================================
  // DETEKSI
  // ================================================================

  /// Deteksi wajah pada satu frame kamera (YUV -> NV21 -> ML Kit).
  Future<List<Face>> detectFromCamera(
    CameraImage image,
    int sensorOrientation,
  ) async {
    final input = _toInputImage(image, sensorOrientation);
    if (input == null) return const [];
    try {
      return await detector.processImage(input);
    } catch (_) {
      return const [];
    }
  }

  InputImage? _toInputImage(CameraImage image, int sensorOrientation) {
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;
    final bytes = yuvToNv21(image);
    if (bytes == null) return null;
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  /// Gabungkan plane YUV_420_888 menjadi buffer NV21 single-plane.
  static Uint8List? yuvToNv21(CameraImage image) {
    if (image.planes.isEmpty) return null;
    if (image.planes.length == 1) return image.planes.first.bytes;

    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final yRowStride = yPlane.bytesPerRow;
    final uvRowStride = uPlane.bytesPerRow;
    final uvPixelStride = uPlane.bytesPerPixel ?? 2;

    final chromaWidth = width ~/ 2;
    final chromaHeight = height ~/ 2;
    final nv21 = Uint8List(width * height + 2 * chromaWidth * chromaHeight);

    var out = 0;
    for (var row = 0; row < height; row++) {
      nv21.setRange(out, out + width, yPlane.bytes, row * yRowStride);
      out += width;
    }
    for (var row = 0; row < chromaHeight; row++) {
      for (var col = 0; col < chromaWidth; col++) {
        nv21[out++] = vPlane.bytes[row * uvRowStride + col * uvPixelStride];
        nv21[out++] = uPlane.bytes[row * uvRowStride + col * uvPixelStride];
      }
    }
    return nv21;
  }

  /// Pilih wajah terbesar dari hasil deteksi.
  static Face? largestFace(List<Face> faces) {
    if (faces.isEmpty) return null;
    Face best = faces.first;
    for (final f in faces.skip(1)) {
      if (f.boundingBox.width > best.boundingBox.width) best = f;
    }
    return best;
  }

  /// Wajah cukup besar (dekat frame) supaya vektor stabil.
  static bool isUsableSize(Face face, Size frameSize) {
    if (frameSize.width <= 0) return true;
    return face.boundingBox.width >= frameSize.width * minFaceWidthRatio;
  }

  // ================================================================
  // VEKTOR GEOMETRI
  // ================================================================

  /// Bangun vektor fitur skala-invariant dari landmark wajah.
  /// Null bila landmark tidak lengkap.
  static List<double>? embedFace(Face face) {
    math.Point<int>? lm(FaceLandmarkType t) => face.landmarks[t]?.position;

    final le = lm(FaceLandmarkType.leftEye);
    final re = lm(FaceLandmarkType.rightEye);
    final nose = lm(FaceLandmarkType.noseBase);
    final mL = lm(FaceLandmarkType.leftMouth);
    final mR = lm(FaceLandmarkType.rightMouth);
    final mB = lm(FaceLandmarkType.bottomMouth);
    final eL = lm(FaceLandmarkType.leftEar);
    final eR = lm(FaceLandmarkType.rightEar);

    if (le == null ||
        re == null ||
        nose == null ||
        mL == null ||
        mR == null ||
        mB == null ||
        eL == null ||
        eR == null) {
      return null;
    }

    double d(math.Point<int> a, math.Point<int> b) =>
        math.sqrt(((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y))
            .toDouble());

    final eyeDist = d(le, re);
    if (eyeDist <= 0) return null;

    final eyeMidX = (le.x + re.x) / 2;
    final eyeMidY = (le.y + re.y) / 2;
    final mouthMidX = (mL.x + mR.x) / 2;
    final mouthMidY = (mL.y + mR.y) / 2;
    final bbox = face.boundingBox;

    // Semua komponen dinormalisasi terhadap jarak kedua mata.
    double f(double dx, double dy) => math.sqrt(dx * dx + dy * dy) / eyeDist;

    return [
      f((eL.x - eR.x).toDouble(), (eL.y - eR.y).toDouble()), // span telinga
      f((mR.x - mL.x).toDouble(), (mR.y - mL.y).toDouble()), // lebar mulut
      f((mB.x - nose.x).toDouble(), (mB.y - nose.y).toDouble()), // hidung-dagu
      f(nose.x - eyeMidX, nose.y - eyeMidY), // pusat mata -> hidung
      f(mouthMidX - eyeMidX, mouthMidY - eyeMidY), // pusat mata -> mulut
      bbox.width / bbox.height, // aspek rasio wajah
      f((eL.x - le.x).toDouble(), (eL.y - le.y).toDouble()), // mata kiri-telinga
      f((re.x - eR.x).toDouble(), (re.y - eR.y).toDouble()), // mata kanan-telinga
      f((mL.x - nose.x).toDouble(), (mL.y - nose.y).toDouble()),
      f((mR.x - nose.x).toDouble(), (mR.y - nose.y).toDouble()),
      f(mB.x - mouthMidX, mB.y - mouthMidY),
      f(nose.x - mouthMidX, nose.y - mouthMidY),
      bbox.width / eyeDist,
      bbox.height / eyeDist,
    ];
  }

  static List<double> averageVectors(Iterable<List<double>> vectors) {
    final list = vectors.where((v) => v.isNotEmpty).toList();
    if (list.isEmpty) return const [];
    final len = list.first.length;
    final avg = List<double>.filled(len, 0);
    for (final v in list) {
      for (var i = 0; i < len && i < v.length; i++) {
        avg[i] += v[i] / list.length;
      }
    }
    return avg;
  }

  static double euclideanDistance(List<double> a, List<double> b) {
    final len = math.min(a.length, b.length);
    var sum = 0.0;
    for (var i = 0; i < len; i++) {
      final diff = a[i] - b[i];
      sum += diff * diff;
    }
    return math.sqrt(sum);
  }

  // ================================================================
  // PENYIMPANAN LOKAL (JSON di SharedPreferences)
  // ================================================================

  Future<Map<String, dynamic>> _loadAll() async {
    final prefs = await _db;
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAll(Map<String, dynamic> all) async {
    final prefs = await _db;
    await prefs.setString(_storageKey, jsonEncode(all));
  }

  /// Simpan vektor rata-rata dari beberapa sampel pose.
  Future<void> enroll({
    required String studentId,
    required String nis,
    required List<List<double>> samples,
  }) async {
    final vector = averageVectors(samples);
    if (vector.isEmpty) return;
    final all = await _loadAll();
    all[nis] = {
      'studentId': studentId,
      'nis': nis,
      'vector': vector,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    await _saveAll(all);
  }

  Future<bool> isEnrolled(String nis) async =>
      (await _loadAll()).containsKey(nis);

  Future<List<String>> enrolledNis() async =>
      (await _loadAll()).keys.toList();

  /// Cari kandidat terbaik untuk sebuah vektor wajah.
  Future<FaceMatchResult?> findBestMatch(List<double> vector) async {
    if (vector.isEmpty) return null;
    final all = await _loadAll();
    String? bestNis;
    var bestDistance = double.infinity;
    for (final entry in all.entries) {
      final raw = entry.value['vector'];
      if (raw is! List) continue;
      final stored = raw.cast<num>().map((e) => e.toDouble()).toList();
      final dist = euclideanDistance(vector, stored);
      if (dist < bestDistance) {
        bestDistance = dist;
        bestNis = entry.key;
      }
    }
    if (bestNis == null || bestDistance > matchThreshold) return null;
    return FaceMatchResult(nis: bestNis, distance: bestDistance);
  }

  /// Hapus pendaftaran wajah seorang siswa.
  Future<void> forget(String nis) async {
    final all = await _loadAll();
    if (all.remove(nis) != null) await _saveAll(all);
  }
}
