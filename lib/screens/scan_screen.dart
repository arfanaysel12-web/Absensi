import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';
import '../providers/attendance_provider.dart';
import '../services/api_service.dart';
import '../services/face_service.dart';
import '../theme/app_colors.dart';
import '../widgets/scan_result_sheet.dart';

enum ScanMode { qr, face }

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen>
    with SingleTickerProviderStateMixin {
  ScanMode _mode = ScanMode.qr;
  bool _processing = false; // sedang memeriksa absensi ke server
  bool _torchOn = false;

  // ---- Face Recognition (kamera depan + deteksi live) ----
  CameraController? _faceController;
  bool _faceCameraReady = false;
  String? _faceCameraError;
  CameraImage? _latestFrame;
  bool _liveBusy = false;
  List<Face> _lastFaces = const [];
    bool _faceInFrame = false;
  DateTime? _inFrameSince;

  late final AnimationController _lineController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  int _demoIndex = 0;
  static const List<String> _demoCards = [
    'ATD-2210001',
    'ATD-2210003',
    'ATD-2210006',
    'ATD-2210010',
    'ATD-2210012',
    'ATD-2210014',
  ];

  /// Progres visual saat wajah stabil di dalam frame (0.0 – 1.0).
  double _faceStableProgress = 0.0;
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    _lineController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _lineController.dispose();
    unawaited(_cameraController.dispose().catchError((_) {}));
    final face = _faceController;
    _faceController = null;
    if (face != null) unawaited(_shutdownFaceCamera(face));
    super.dispose();
  }

  static Future<void> _shutdownFaceCamera(CameraController c) async {
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    try {
      await c.dispose();
    } catch (_) {}
  }

  // ================================================================
  // HELPERS
  // ================================================================

  String _fmtTime(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    return RegExp(r'(\d{2}:\d{2})').firstMatch(raw)?.group(1) ?? raw;
  }

  AttendanceStatus _mapStatus(String? s) => switch (s) {
        'hadir' => AttendanceStatus.hadir,
        'terlambat' => AttendanceStatus.terlambat,
        'izin' => AttendanceStatus.izin,
        _ => AttendanceStatus.alfa,
      };

  String _shortCode(String code) =>
      code.length <= 26 ? code : '${code.substring(0, 26)}...';

  Future<void> _pauseCamera() async {
    try {
      await _cameraController.stop();
    } catch (_) {}
  }

  Future<void> _resumeCamera() async {
    if (_mode != ScanMode.qr || !mounted) return;
    try {
      await _cameraController.start();
    } catch (_) {}
  }

  Future<void> _recreateCamera() async {
    final old = _cameraController;
    try {
      await old.stop();
    } catch (_) {}
    try {
      await old.dispose();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _torchOn = false;
      _cameraController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
    });
  }

  Future<void> _toggleTorch() async {
    try {
      await _cameraController.toggleTorch();
      if (mounted) setState(() => _torchOn = !_torchOn);
    } catch (_) {}
  }

  void _switchMode(ScanMode mode) {
    if (_mode == mode) return;

    // 1. Bersihkan kamera depan jika sedang aktif.
    if (_mode == ScanMode.face) {
      _cancelFaceStableProgress();
      final c = _faceController;
      if (c != null && c.value.isStreamingImages) {
        unawaited(c.stopImageStream().catchError((_) {}));
      }
    }

    // 2. Buat controller MobileScanner baru agar state bersih
    //    saat kembali ke mode QR (mencegah controller state kotor).
    final oldScanner = _cameraController;
    setState(() {
      _torchOn = false;
      _cameraController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
      _mode = mode;
      _lastFaces = const [];
      _faceInFrame = false;
      _inFrameSince = null;
    });
    unawaited(oldScanner.dispose().catchError((_) {}));

    // 3. Inisialisasi kamera depan jika pindah ke Face ID.
    if (mode == ScanMode.face) {
      unawaited(_initFaceCamera());
    }
  }

  // ================================================================
  // KAMERA DEPAN (FACE RECOGNITION)
  // ================================================================

  Future<void> _initFaceCamera() async {
    if (_faceController != null && _faceCameraReady) return;
    if (!mounted) return;

    if (kIsWeb) {
      setState(() {
        _faceCameraError = null;
        _faceCameraReady = false;
      });
      return;
    }

    setState(() {
      _faceCameraError = null;
      _faceCameraReady = false;
    });

    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _faceCameraError = 'Kamera tidak ditemukan.');
        return;
      }
      var desc = cameras.first;
      for (final c in cameras) {
        if (c.lensDirection == CameraLensDirection.front) desc = c;
      }

      final controller = CameraController(desc, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await controller.initialize();
      if (!mounted) {
        await _shutdownFaceCamera(controller);
        return;
      }

      setState(() {
        _faceController = controller;
        _faceCameraReady = true;
      });
      await controller.startImageStream(_onFaceFrame);
    } on CameraException catch (e) {
      if (!mounted) return;
      final detail = switch (e.code) {
        'CameraAccessDenied' ||
        'CameraAccessDeniedWithoutPrompt' ||
        'CameraAccessRestricted' =>
          'Akses kamera ditolak.\nIzinkan kamera di pengaturan perangkat.',
        'CameraNotFound' => 'Kamera tidak ditemukan di perangkat.',
        'CameraUnavailable' => 'Kamera sedang dipakai aplikasi lain.',
        _ => 'Kamera gagal dijalankan.\n${e.description ?? 'Coba lagi.'}',
      };
      setState(() => _faceCameraError = detail);
    } catch (_) {
      if (mounted) setState(() => _faceCameraError = 'Gagal menyiapkan kamera.');
    }
  }

  Future<void> _retryFaceCamera() async {
    final old = _faceController;
    setState(() {
      _faceController = null;
      _faceCameraReady = false;
    });
    if (old != null) await _shutdownFaceCamera(old);
    await _initFaceCamera();
  }

  void _onFaceFrame(CameraImage image) {
    _latestFrame ??= image;
    if (_liveBusy || !mounted || _processing) return;
    _liveBusy = true;
    scheduleMicrotask(() async {
      try {
        final frame = _latestFrame;
        final controller = _faceController;
        if (frame == null || controller == null || !mounted) return;

        final size = Size(frame.width.toDouble(), frame.height.toDouble());
        final faces = await FaceService.instance
            .detectFromCamera(frame, controller.description.sensorOrientation);
        if (!mounted) return;

        setState(() {
          _lastFaces = faces;
          _updateInFrameState(faces, size);
        });

        // Auto verifikasi setelah wajah stabil di dalam frame.
        final since = _inFrameSince;
        if (_faceInFrame &&
            !_processing &&
            since != null &&
            DateTime.now().difference(since).inMilliseconds >= 1400) {
          _cancelFaceStableProgress();
          unawaited(_verifyFace());
        }
      } catch (_) {
        // Deteksi live boleh gagal sesaat; frame berikutnya dicoba lagi.
      } finally {
        _liveBusy = false;
      }
    });
  }

  void _updateInFrameState(List<Face> faces, Size frameSize) {
    final face = FaceService.largestFace(faces);
    var inFrame = false;
    if (face != null && FaceService.isUsableSize(face, frameSize)) {
      final box = face.boundingBox;
      final cx = (box.left + box.right) / 2 / frameSize.width;
      final cy = (box.top + box.bottom) / 2 / frameSize.height;
      inFrame = (cx - 0.5).abs() <= 0.17 && (cy - 0.5).abs() <= 0.22;
    }
    if (inFrame) {
      _inFrameSince ??= DateTime.now();
      _startFaceStableProgress();
    } else {
      _inFrameSince = null;
      _cancelFaceStableProgress();
    }
    _faceInFrame = inFrame;
  }

  /// Progress bar visual: 0 → 1 selama 1.4 detik saat wajah stabil.
  static const Duration _stableDuration = Duration(milliseconds: 1400);
  DateTime? _progressStart;

  void _startFaceStableProgress() {
    if (_progressTimer != null) return; // sudah berjalan
    _progressStart = DateTime.now();
    _faceStableProgress = 0.0;
    _progressTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_progressStart == null || !mounted) return;
      final elapsed = DateTime.now().difference(_progressStart!).inMilliseconds;
      final p = (elapsed / _stableDuration.inMilliseconds).clamp(0.0, 1.0);
      if (mounted) setState(() => _faceStableProgress = p);
    });
  }

  void _cancelFaceStableProgress() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _progressStart = null;
    if (_faceStableProgress > 0 && mounted) {
      setState(() => _faceStableProgress = 0.0);
    }
  }

  // ================================================================
  // ALUR SCAN QR -> REST API
  // ================================================================

  void _onDetect(BarcodeCapture capture) {
    if (_processing) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      HapticFeedback.selectionClick();
      unawaited(_processPayload(value));
      return;
    }
  }

  Future<void> _processPayload(String raw) async {
    if (_processing) return;
    final code = raw.trim();

    // Kartu pelajar Attendify: ATD-xxxxxxx, atau NIS polos.
    final valid = RegExp(
      r'^(?:ATD-)?\d{4,15}$',
      caseSensitive: false,
    ).hasMatch(code);
    if (!valid) {
      HapticFeedback.heavyImpact();
      await ScanResultSheet.showError(
        context,
        title: 'QR / Barcode Tidak Valid',
        detail:
            '"${_shortCode(code)}" bukan format kartu pelajar yang dikenali.\n'
            'Gunakan kode ATD-xxxxxxx atau NIS.',
        actionLabel: 'Oke',
      );
      return;
    }

    await _checkInCode(code.toUpperCase());
  }

  /// Kirim kode hasil scan ke server dan tampilkan hasilnya.
  Future<void> _checkInCode(
    String code, {
    bool allowOfflineFallback = false,
  }) async {
    if (_processing) return;
    setState(() => _processing = true);
    await _pauseCamera();

    Map<String, dynamic>? data;
    ApiException? error;
    try {
      data = await ApiService.scanCard(code);
    } on ApiException catch (e) {
      error = e;
    } catch (_) {
      error = ApiException('Terjadi kesalahan tak terduga', -99);
    }

    if (!mounted) return;

    try {
      if (error == null && data != null) {
        // Segarkan data dashboard/riwayat di belakang layar.
        unawaited(context.read<AttendanceProvider>().syncFromApi());
        await _showApiSuccess(data);
      } else {
        await _handleScanFailure(
          error!,
          scannedCode: code,
          allowOfflineFallback: allowOfflineFallback,
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
      await _resumeCamera();
    }
  }

  Future<void> _showApiSuccess(Map<String, dynamic> data) async {
    final record =
        (data['record'] as Map?)?.cast<String, dynamic>() ?? const {};
    final student = (data['student'] as Map?)?.cast<String, dynamic>();

    HapticFeedback.mediumImpact();
    await ScanResultSheet.showSuccess(
      context,
      name: student?['name'] as String? ?? '-',
      nis: student?['nis']?.toString(),
      className: student?['className'] as String?,
      time: _fmtTime(record['checkIn'] as String?),
      status: _mapStatus(record['status'] as String?),
    );
  }

  Future<void> _handleScanFailure(
    ApiException e, {
    required String scannedCode,
    required bool allowOfflineFallback,
  }) async {
    HapticFeedback.vibrate();

    // Sudah absen / tercatat izin hari ini.
    if (e.statusCode == 409 && e.data != null) {
      final record =
          (e.data!['record'] as Map?)?.cast<String, dynamic>() ?? const {};
      final already = e.data!['alreadyCheckedIn'] == true;
      await ScanResultSheet.showAlreadyCheckedIn(
        context,
        title: already ? 'Sudah Absen Hari Ini' : 'Scan Ditolak',
        name: e.data!['studentName'] as String? ?? '-',
        time: already ? _fmtTime(record['checkIn'] as String?) : '-',
        detail: e.data!['detail'] as String? ?? e.message,
      );
      return;
    }

    // Server tidak terjangkau -> fallback demo lokal (hanya tombol simulasi).
    if (allowOfflineFallback && e.statusCode < 0) {
      await _offlineDemoCheckIn(scannedCode);
      return;
    }

    switch (e.statusCode) {
      case 404:
        await ScanResultSheet.showError(
          context,
          title: 'Kartu Tidak Ditemukan',
          detail:
              'Kode "${_shortCode(scannedCode)}" tidak terdaftar '
              'sebagai kartu pelajar.\nPeriksa kembali kartu atau hubungi admin.',
          actionLabel: 'Oke',
        );
      case 403:
        await ScanResultSheet.showError(
          context,
          title: 'Kartu Bermasalah',
          detail: '${e.message}\nHubungi petugas untuk aktivasi kartu.',
          actionLabel: 'Mengerti',
        );
      default:
        final networkIssue = e.statusCode < 0 || e.statusCode >= 500;
        await ScanResultSheet.showError(
          context,
          title: networkIssue ? 'Gagal Terhubung ke Server' : 'Absensi Gagal',
          detail: networkIssue
              ? '${e.message}\n'
                  'Pastikan server API berjalan lalu coba lagi.'
              : e.message,
          actionLabel: networkIssue ? 'Coba Lagi' : 'Oke',
        );
    }
  }

  /// Demo offline: catat lewat provider dummy bila server tidak jalan.
  Future<void> _offlineDemoCheckIn(String code) async {
    final digits = RegExp(r'\d+').firstMatch(code)?.group(0) ?? '';
    final provider = context.read<AttendanceProvider>();
    final target = provider.students.firstWhere(
      (s) => s.nis == digits,
      orElse: () => provider.students.first,
    );
    await _offlineDemoRecord(target, AttendanceMethod.qr);
  }

  Future<void> _offlineDemoRecord(
      Student target, AttendanceMethod method) async {
    final provider = context.read<AttendanceProvider>();
    provider.simulateScan(studentId: target.id, method: method);
    final record = provider.todayRecordOf(target.id);
    final student = provider.studentById(target.id) ?? target;

    if (!mounted) return;
    await ScanResultSheet.showSuccess(
      context,
      name: student.name,
      nis: student.nis,
      className: student.className,
      time: record?.timeLabel ?? '-',
      status: record?.status ?? AttendanceStatus.hadir,
      methodLabel:
          method == AttendanceMethod.face ? 'Face Recognition' : 'Scan Kartu',
      methodIcon: method == AttendanceMethod.face
          ? Icons.face_retouching_natural_rounded
          : Icons.qr_code_scanner_rounded,
    );
  }

  // ================================================================
  // TOMBOL SIMULASI & INPUT MANUAL
  // ================================================================

  Future<void> _simulateScan() async {
    if (_processing) return;

    // Mode Face ID: verifikasi wajah sungguhan.
    if (_mode == ScanMode.face) {
      await _verifyFace();
      return;
    }

    final code = _demoCards[_demoIndex++ % _demoCards.length];
    await _checkInCode(code, allowOfflineFallback: true);
  }

  /// Face Recognition: ambil frame terakhir -> deteksi -> cocokkan ->
  /// check-in via REST API (method=face).
  Future<void> _verifyFace() async {
    if (_processing || _mode != ScanMode.face) return;
    if (kIsWeb) {
      await ScanResultSheet.showError(context,
          title: 'Tidak Didukung',
          detail: 'Face Recognition hanya tersedia di aplikasi Android.\nGunakan Scan Kartu atau Input Kode Manual.',
          actionLabel: 'Oke');
      return;
    }
    _cancelFaceStableProgress();
    final controller = _faceController;
    if (controller == null || !_faceCameraReady) return;

    setState(() => _processing = true);
    try {
      final frame = _latestFrame;
      if (frame == null) {
        await ScanResultSheet.showError(context,
            title: 'Kamera Belum Siap',
            detail: 'Tunggu sesaat lalu coba lagi.',
            actionLabel: 'Oke');
        return;
      }

      final faces = await FaceService.instance.detectFromCamera(
          frame, controller.description.sensorOrientation);
      final face = FaceService.largestFace(faces);
      if (!mounted) return;

      if (face == null) {
        HapticFeedback.heavyImpact();
        await ScanResultSheet.showError(context,
            title: 'Wajah Tidak Terdeteksi',
            detail:
                'Posisikan wajah di dalam lingkaran\ndengan pencahayaan cukup.',
            actionLabel: 'Coba Lagi');
        return;
      }

      final sizeOk = FaceService.isUsableSize(
          face, Size(frame.width.toDouble(), frame.height.toDouble()));
      final vector = FaceService.embedFace(face);
      if (!sizeOk || vector == null) {
        await ScanResultSheet.showError(context,
            title: 'Wajah Kurang Jelas',
            detail: 'Dekatkan wajah dan hadap kamera lurus lalu coba lagi.',
            actionLabel: 'Coba Lagi');
        return;
      }

      await _matchAndCheckIn(vector);
    } catch (_) {
      if (mounted) {
        await ScanResultSheet.showError(context,
            title: 'Terjadi Kesalahan',
            detail: 'Gagal memproses gambar wajah. Coba lagi.',
            actionLabel: 'Oke');
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  /// Cocokkan vektor wajah dengan data terdaftar lalu proses absensi.
  Future<void> _matchAndCheckIn(List<double> vector) async {
    final enrolled = await FaceService.instance.enrolledNis();
    if (!mounted) return;

    // Belum ada pendaftaran sama sekali -> arahkan daftar dulu.
    if (enrolled.isEmpty) {
      await ScanResultSheet.showAlreadyCheckedIn(context,
          title: 'Belum Ada Wajah Terdaftar',
          name: '',
          time: '-',
          detail:
              'Daftarkan wajah siswa terlebih dahulu\nmelalui Detail Siswa > Pendaftaran Wajah.');
      return;
    }

    final match = await FaceService.instance.findBestMatch(vector);
    if (!mounted) return;
    if (match == null) {
      HapticFeedback.vibrate();
      await ScanResultSheet.showError(context,
          title: 'Wajah Tidak Dikenali',
          detail:
              'Tidak cocok dengan data siswa manapun.\nGunakan Scan Kartu atau daftarkan ulang wajah.',
          actionLabel: 'Coba Lagi');
      return;
    }

    final provider = context.read<AttendanceProvider>();
    Student? student;
    for (final s in provider.students) {
      if (s.nis == match.nis || s.id == match.nis) {
        student = s;
        break;
      }
    }
    if (student == null) {
      await ScanResultSheet.showError(context,
          title: 'Data Siswa Tidak Ditemukan',
          detail: 'NIS ${match.nis} tidak ada di data aplikasi.',
          actionLabel: 'Oke');
      return;
    }

    final dbId = int.tryParse(student.id) ?? int.tryParse(match.nis);
    if (dbId == null || !provider.isSyncedFromApi) {
      await _offlineDemoRecord(student, AttendanceMethod.face);
      return;
    }

    Map<String, dynamic>? data;
    ApiException? failure;
    try {
      data =
          await ApiService.checkIn(studentId: dbId, method: AttendanceMethod.face);
    } on ApiException catch (e) {
      failure = e;
    } catch (_) {
      failure = ApiException('Terjadi kesalahan tak terduga', -99);
    }
    if (!mounted) return;

    if (failure == null && data != null) {
      unawaited(provider.syncFromApi());
      HapticFeedback.mediumImpact();
      final record =
          (data['record'] as Map?)?.cast<String, dynamic>() ?? const {};
      final stu = (data['student'] as Map?)?.cast<String, dynamic>();
      await ScanResultSheet.showSuccess(
        context,
        name: stu?['name'] as String? ?? student.name,
        nis: stu?['nis']?.toString() ?? student.nis,
        className: stu?['className'] as String? ?? student.className,
        time: _fmtTime(record['checkIn'] as String?),
        status: _mapStatus(record['status'] as String?),
        methodLabel: 'Face Recognition',
        methodIcon: Icons.face_retouching_natural_rounded,
      );
      return;
    }

    final e = failure!;
    if (e.statusCode == 409 && e.data != null) {
      final record =
          (e.data!['record'] as Map?)?.cast<String, dynamic>() ?? const {};
      final already = e.data!['alreadyCheckedIn'] == true;
      await ScanResultSheet.showAlreadyCheckedIn(
        context,
        title: already ? 'Sudah Absen Hari Ini' : 'Scan Ditolak',
        name: e.data!['studentName'] as String? ?? '-',
        time: already ? _fmtTime(record['checkIn'] as String?) : '-',
        detail: e.data!['detail'] as String? ?? e.message,
      );
      return;
    }
    if (e.statusCode < 0) {
      await _offlineDemoRecord(student, AttendanceMethod.face);
      return;
    }
    await ScanResultSheet.showError(context,
        title: e.statusCode >= 500 ? 'Gagal Terhubung ke Server' : 'Absensi Gagal',
        detail: e.message,
        actionLabel: e.statusCode >= 500 ? 'Coba Lagi' : 'Oke');
  }

  Future<void> _openManualInput() async {
    final textController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(dialogContext).brightness == Brightness.dark
              ? AppColors.surfaceDark
              : AppColors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Input Kode Manual',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masukkan kode kartu pelajar atau NIS untuk menguji '
                'tanpa kamera fisik.',
                style: TextStyle(fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: textController,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'ATD-2210007'),
                onSubmitted: (value) =>
                    Navigator.of(dialogContext).pop(value.trim()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(textController.text.trim()),
              style: FilledButton.styleFrom(backgroundColor: AppColors.blue600),
              child: const Text('Periksa'),
            ),
          ],
        );
      },
    );

    if (code == null || code.isEmpty || !mounted) return;
    await _processPayload(code);
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy900,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navy800.withValues(alpha: 0.97),
                    AppColors.navy900,
                    const Color(0xFF04101F),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    child: Column(
                      children: [
                        _buildModeSwitch(),
                        const SizedBox(height: 22),
                        _buildViewfinder(),
                        const SizedBox(height: 26),
                        _buildInstructionCard(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child:
                  const Icon(Icons.close_rounded, color: AppColors.white, size: 21),
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Scan Absensi',
                  style: TextStyle(
                      color: AppColors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700)),
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _cameraController,
                builder: (context, cameraState, _) {
                  final status = _processing
                      ? 'Memeriksa ke server...'
                      : cameraState.isRunning
                          ? 'Kamera aktif'
                          : cameraState.error != null
                              ? 'Kamera tidak tersedia'
                              : 'Menyiapkan kamera...';
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      status,
                      key: ValueKey(status),
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 11.5),
                    ),
                  );
                },
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(Icons.fiber_manual_record, color: AppColors.danger, size: 9),
                SizedBox(width: 6),
                Text('LIVE',
                    style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          _modeTab(ScanMode.qr, Icons.qr_code_scanner_rounded, 'QR Kartu'),
          _modeTab(ScanMode.face, Icons.face_retouching_natural_rounded,
              'Face ID'),
        ],
      ),
    );
  }

  Widget _modeTab(ScanMode mode, IconData icon, String label) {
    final selected = _mode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGradient : null,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? AppColors.white : Colors.white38),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.white : Colors.white38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewfinder() {
    final isFace = _mode == ScanMode.face;
    return AspectRatio(
      aspectRatio: 3 / 3.4,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isFace
                ? [AppColors.navy700, AppColors.navy900]
                : [const Color(0xFF0A1F45), const Color(0xFF060D1D)],
          ),
          borderRadius: BorderRadius.circular(30),
          border:
              Border.all(color: Colors.white.withValues(alpha: 0.07), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: (isFace ? AppColors.info : AppColors.cyan500)
                  .withValues(alpha: 0.22),
              blurRadius: 40,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Gunakan conditional langsung (bukan AnimatedSwitcher)
              // agar hanya satu kamera yang aktif dalam widget tree.
              if (isFace)
                KeyedSubtree(
                    key: const ValueKey('face'), child: _buildFaceCamera())
              else
                KeyedSubtree(
                    key: const ValueKey('qr'), child: _buildQrCamera()),
              CustomPaint(
                painter:
                    _CornerPainter(color: isFace ? AppColors.cyan400 : AppColors.cyan500),
                child: const SizedBox.expand(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 34,
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(-0.35, 0),
                          end: const Offset(0.35, 0))
                      .animate(CurvedAnimation(
                          parent: _lineController, curve: Curves.easeInOut)),
                  child: Center(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.55,
                      height: 2.2,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          AppColors.cyan400.withValues(alpha: 0),
                          AppColors.cyan400,
                          AppColors.cyan400.withValues(alpha: 0)
                        ]),
                        boxShadow: [
                          BoxShadow(
                              color: AppColors.cyan400.withValues(alpha: 0.7),
                              blurRadius: 12)
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Preview kamera + tombol torch + overlay proses (mode QR).
  Widget _buildQrCamera() {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          key: ValueKey(_cameraController),
          controller: _cameraController,
          onDetect: _onDetect,
          errorBuilder: _cameraErrorBuilder,
          placeholderBuilder: _cameraPlaceholderBuilder,
        ),
        if (!_processing)
          Positioned(
            top: 18,
            right: 18,
            child: GestureDetector(
              onTap: _toggleTorch,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _torchOn
                      ? AppColors.cyan400.withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: Icon(
                  _torchOn
                      ? Icons.flash_on_rounded
                      : Icons.flash_off_rounded,
                  color: _torchOn ? AppColors.cyan400 : Colors.white60,
                  size: 19,
                ),
              ),
            ),
          ),
        if (_processing)
          Container(
            color: AppColors.navy900.withValues(alpha: 0.62),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                        strokeWidth: 3, color: AppColors.cyan400),
                  ),
                  const SizedBox(height: 14),
                  Text('Memeriksa ke server...',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _cameraPlaceholderBuilder(BuildContext context) {
    return Container(
      color: AppColors.navy900,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.cyan400),
            ),
            SizedBox(height: 14),
            Text('Menyiapkan kamera...',
                style: TextStyle(color: Colors.white38, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }

  Widget _cameraErrorBuilder(
      BuildContext context, MobileScannerException error) {
    final bool denied =
        error.errorCode == MobileScannerErrorCode.permissionDenied;

    final String title =
        denied ? 'Akses Kamera Ditolak' : 'Kamera Tidak Tersedia';
    final String detail = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => kIsWeb
          ? 'Izinkan akses kamera lewat ikon gembok di address bar browser,\n'
              'lalu tekan "Coba Lagi".\n'
              'Atau gunakan "Input Kode Manual" di bawah.'
          : 'Izinkan akses kamera di pengaturan perangkat,\n'
              'lalu tekan "Coba Lagi".\n'
              'Atau gunakan "Input Kode Manual" di bawah.',
      MobileScannerErrorCode.unsupported => kIsWeb
          ? 'Browser tidak bisa mengakses kamera.\n'
              'Pastikan halaman dibuka lewat localhost/HTTPS\n'
              'dan kamera tidak sedang dipakai aplikasi lain.'
          : 'Kamera tidak terdeteksi di perangkat ini.\n'
              'Gunakan "Input Kode Manual" di bawah.',
      _ => kIsWeb
          ? 'Browser gagal menyiapkan kamera (${_shortErrorDetail(error)}).\n'
              'Periksa izin kamera browser lalu tekan "Coba Lagi".'
          : 'Kamera gagal menyiapkan (${_shortErrorDetail(error)}).\n'
              'Gunakan "Input Kode Manual" di bawah.',
    };

    return Container(
      color: AppColors.navy900,
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied
                  ? Icons.videocam_off_rounded
                  : Icons.no_photography_outlined,
              color: Colors.white24,
              size: 52,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 12,
                  height: 1.55),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _recreateCamera,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cyan400,
                side: BorderSide(
                    color: AppColors.cyan400.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortErrorDetail(MobileScannerException e) {
    final raw = e.errorDetails?.message?.trim() ?? '';
    if (raw.isEmpty) return 'kendala tak terduga';
    return raw.length <= 70 ? raw : '${raw.substring(0, 70)}...';
  }

  /// Kamera depan + lingkaran frame + status deteksi live (mode Face ID).
  Widget _buildFaceCamera() {
    if (kIsWeb) return _buildFacePreview();

    final ringColor = _faceInFrame ? AppColors.success : AppColors.cyan400;
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildFacePreview(),
        // Scrim gelap agar ring frame lebih kontras.
        Container(color: AppColors.navy900.withValues(alpha: 0.35)),
        Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 190,
            height: 230,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(120),
              border: Border.all(color: ringColor.withValues(alpha: 0.75), width: 2.5),
              gradient: RadialGradient(colors: [
                ringColor.withValues(alpha: _faceInFrame ? 0.16 : 0.10),
                Colors.transparent,
              ]),
              boxShadow: [
                BoxShadow(color: ringColor.withValues(alpha: 0.25), blurRadius: 44),
              ],
            ),
          ),
        ),
        if (_processing)
          Container(
            color: AppColors.navy900.withValues(alpha: 0.62),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 42,
                    height: 42,
                    child: CircularProgressIndicator(
                        strokeWidth: 3, color: AppColors.cyan400),
                  ),
                  const SizedBox(height: 14),
                  Text('Menganalisis wajah...',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          )
        else ...[
          Positioned(
            left: 0,
            right: 0,
            bottom: 18,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: (_faceInFrame ? AppColors.success : Colors.white)
                      .withValues(alpha: _faceInFrame ? 0.15 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _faceInFrame
                          ? Icons.check_circle_rounded
                          : Icons.center_focus_strong_rounded,
                      size: 14,
                      color: _faceInFrame ? AppColors.success : Colors.white54,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _faceHintText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _faceInFrame
                            ? AppColors.success
                            : Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Progress bar saat wajah stabil (otomatis absen).
          if (_faceInFrame && _faceStableProgress > 0)
            Positioned(
              left: 30,
              right: 30,
              bottom: 50,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _faceStableProgress,
                      minHeight: 4,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _faceStableProgress >= 1.0
                            ? AppColors.success
                            : AppColors.cyan400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _faceStableProgress >= 1.0
                        ? 'Mengirim absensi...'
                        : 'Wajah terdeteksi - tahan posisi (${(_faceStableProgress * 100).round()}%)',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: _faceStableProgress >= 1.0
                          ? AppColors.success
                          : Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  String get _faceHintText {
    if (!_faceCameraReady) return 'Menyiapkan kamera...';
    if (FaceService.largestFace(_lastFaces) == null) {
      return 'Arahkan wajah ke kamera';
    }
    if (!_faceInFrame) return 'Posisikan wajah di dalam lingkaran';
    if (_faceStableProgress >= 1.0) return 'Mengirim absensi...';
    return 'Wajah terdeteksi - tahan posisi';
  }

  Widget _buildFacePreview() {
    if (kIsWeb) {
      return Container(
        color: AppColors.navy900,
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.face_retouching_natural_rounded,
                  color: Colors.white24, size: 52),
              const SizedBox(height: 14),
              const Text('Face Recognition',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Fitur ini hanya tersedia di aplikasi Android.\n'
                'Silakan gunakan Scan Kartu atau Input Kode Manual.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 12,
                    height: 1.55),
              ),
            ],
          ),
        ),
      );
    }
    if (_faceCameraError != null) {
      return Container(
        color: AppColors.navy900,
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined,
                  color: Colors.white24, size: 46),
              const SizedBox(height: 12),
              Text('Kamera Tidak Tersedia',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                _faceCameraError!,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 11.5,
                    height: 1.5),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _retryFaceCamera,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba Lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cyan400,
                  side: BorderSide(
                      color: AppColors.cyan400.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!_faceCameraReady || _faceController == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.cyan400),
            ),
            SizedBox(height: 14),
            Text('Menyiapkan kamera...',
                style: TextStyle(color: Colors.white38, fontSize: 12.5)),
          ],
        ),
      );
    }
    return CameraPreview(_faceController!);
  }

  Widget _buildInstructionCard() {
    final isFace = _mode == ScanMode.face;
    final busy = _processing;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              isFace
                  ? 'Posisikan wajah di dalam lingkaran,\npastikan pencahayaan cukup'
                  : 'Arahkan kamera ke QR Code\npada kartu pelajar',
              key: ValueKey(isFace),
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                  height: 1.5),
            ),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: _simulateScan,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: busy ? null : AppColors.primaryGradient,
                color: busy ? Colors.white24 : null,
                borderRadius: BorderRadius.circular(16),
                boxShadow: busy
                    ? null
                    : [
                        BoxShadow(
                            color: AppColors.blue600.withValues(alpha: 0.45),
                            blurRadius: 20,
                            offset: const Offset(0, 8))
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(busy ? Icons.hourglass_top_rounded : (isFace ? Icons.face_rounded : Icons.qr_code_scanner_rounded),
                      color: AppColors.white, size: 19),
                  const SizedBox(width: 8),
                  Text(
                    _processing
                        ? 'Memeriksa...'
                        : (isFace ? 'Absen' : 'Absen dengan Kartu'),
                    style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          if (!isFace) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _openManualInput,
              icon: const Icon(Icons.keyboard_alt_outlined,
                  size: 15, color: Colors.white38),
              label: const Text('Input Kode Manual (Test)',
                  style: TextStyle(
                      fontSize: 11.5,
                      color: Colors.white38,
                      fontWeight: FontWeight.w500)),
            ),
          ],
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;

  _CornerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    const length = 34.0;
    const inset = 26.0;

    final path = Path()
      ..moveTo(inset, inset + length)
      ..lineTo(inset, inset)
      ..lineTo(inset + length, inset)
      ..moveTo(size.width - inset - length, inset)
      ..lineTo(size.width - inset, inset)
      ..lineTo(size.width - inset, inset + length)
      ..moveTo(size.width - inset, size.height - inset - length)
      ..lineTo(size.width - inset, size.height - inset)
      ..lineTo(size.width - inset - length, size.height - inset)
      ..moveTo(inset + length, size.height - inset)
      ..lineTo(inset, size.height - inset)
      ..lineTo(inset, size.height - inset - length);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.color != color;
}
