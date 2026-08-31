import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/attendance_provider.dart';
import '../services/face_service.dart';
import '../theme/app_colors.dart';

class FaceRegistrationScreen extends StatefulWidget {
  final String studentId;
  final String studentName;

  const FaceRegistrationScreen(
      {super.key, required this.studentId, required this.studentName});

  @override
  State<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    ('Hadap kamera lurus', Icons.face_rounded),
    ('Kedipkan mata', Icons.remove_red_eye_outlined),
    ('Senyum perlahan', Icons.sentiment_satisfied_alt_rounded),
  ];

  int _step = 0;
  bool _capturing = false;
  bool _done = false;
  String? _hint;
  final List<List<double>> _samples = [];

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  CameraController? _controller;
  bool _cameraReady = false;
  String? _cameraError;
  CameraImage? _latestFrame;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) _shutdown(c);
    _pulse.dispose();
    super.dispose();
  }

  static Future<void> _shutdown(CameraController c) async {
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    try {
      await c.dispose();
    } catch (_) {}
  }

  Future<void> _initCamera() async {
    if (!mounted) return;

    if (kIsWeb) {
      setState(() {
        _cameraError = 'Face Recognition tidak tersedia di browser.\n'
            'Gunakan aplikasi Android untuk mendaftarkan wajah.';
        _cameraReady = false;
        _latestFrame = null;
      });
      return;
    }

    setState(() {
      _cameraError = null;
      _cameraReady = false;
      _latestFrame = null;
    });
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _cameraError = 'Kamera tidak ditemukan.');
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
        await _shutdown(controller);
        return;
      }
      setState(() => _controller = controller);
      await controller.startImageStream((image) {
        _latestFrame ??= image;
      });
      if (mounted) setState(() => _cameraReady = true);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = e.code == 'CameraAccessDenied'
            ? 'Akses kamera ditolak.\nIzinkan kamera di pengaturan perangkat.'
            : 'Kamera gagal dijalankan (${e.description ?? e.code}).';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _cameraError = 'Gagal menyiapkan kamera.');
      }
    }
  }

  Future<void> _retryCamera() async {
    final old = _controller;
    _controller = null;
    if (old != null) await _shutdown(old);
    await _initCamera();
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (_capturing || _done || controller == null || !_cameraReady) return;

    setState(() {
      _capturing = true;
      _hint = null;
    });

    final frame = _latestFrame;
    _latestFrame = null;

    List<double>? vector;
    String? hint;
    try {
      if (frame == null) {
        hint = 'Kamera belum siap, tunggu sesaat lalu coba lagi.';
      } else {
        final faces = await FaceService.instance.detectFromCamera(
            frame, controller.description.sensorOrientation);
        final face = FaceService.largestFace(faces);
        if (face == null) {
          hint = 'Wajah tidak terdeteksi. Posisikan wajah di dalam lingkaran.';
        } else if (!FaceService.isUsableSize(
            face, Size(frame.width.toDouble(), frame.height.toDouble()))) {
          hint = 'Dekatkan wajah ke kamera.';
        } else {
          vector = FaceService.embedFace(face);
          hint = vector == null
              ? 'Wajah kurang jelas. Hadap lurus dengan pencahayaan cukup.'
              : null;
        }
      }
    } catch (_) {
      hint = 'Gagal memproses gambar. Coba lagi.';
    }

    if (!mounted) return;

    if (vector != null) {
      _samples.add(vector);
      if (_step < _steps.length - 1) {
        setState(() {
          _step++;
          _capturing = false;
        });
        return;
      }

      final provider = context.read<AttendanceProvider>();
      final student = provider.studentById(widget.studentId);
      final nis =
          student?.nis.isNotEmpty == true ? student!.nis : widget.studentId;
      try {
        await FaceService.instance.enroll(
            studentId: widget.studentId, nis: nis, samples: _samples);
        if (!mounted) return;
        provider.registerFace(widget.studentId);
        setState(() {
          _capturing = false;
          _done = true;
        });
      } catch (_) {
        setState(() {
          _hint = 'Gagal menyimpan data wajah. Coba lagi.';
          _capturing = false;
        });
      }
      return;
    }

    setState(() {
      _hint = hint;
      _capturing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy900,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(_done),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14)),
                      child: Icon(
                          _done
                              ? Icons.close_rounded
                              : Icons.arrow_back_rounded,
                          color: AppColors.white,
                          size: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pendaftaran Wajah',
                          style: TextStyle(
                              color: AppColors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700)),
                      Text(widget.studentName,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 11.5)),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: _done ? _successView() : _cameraView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_cameraError != null) {
      return Container(
        color: AppColors.navy900,
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined,
                  color: Colors.white24, size: 52),
              const SizedBox(height: 14),
              Text('Kamera Tidak Tersedia',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(_cameraError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.35),
                      fontSize: 12,
                      height: 1.55)),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _retryCamera,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.cyan400,
                  side:
                      BorderSide(color: AppColors.cyan400.withValues(alpha: 0.4)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (!_cameraReady || _controller == null) {
      return const Center(
        child: SizedBox(
            width: 40,
            height: 40,
            child:
                CircularProgressIndicator(strokeWidth: 3, color: AppColors.cyan400)),
      );
    }
    return CameraPreview(_controller!);
  }

  Widget _cameraView() {
    return Column(
      key: const ValueKey('camera'),
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: _buildPreview()),
              Positioned.fill(
                  child: Container(color: AppColors.navy900.withValues(alpha: 0.45))),
              FadeTransition(
                opacity: Tween<double>(begin: 0.5, end: 1)
                    .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.cyan400.withValues(alpha: 0.6), width: 2.5),
                    gradient: RadialGradient(colors: [
                      AppColors.info.withValues(alpha: 0.15),
                      Colors.transparent
                    ]),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.cyan400.withValues(alpha: 0.25),
                          blurRadius: 50)
                    ],
                  ),
                ),
              ),
              if (_capturing)
                Container(
                  color: AppColors.navy900.withValues(alpha: 0.5),
                  child: const Center(
                    child: SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: AppColors.cyan400)),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final active = i <= _step;
                  return Container(
                    width: i == _step ? 26 : 9,
                    height: 9,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.cyan400
                          : Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Text('Langkah ${_step + 1} dari ${_steps.length}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 5),
              Text(_steps[_step].$1,
                  style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                child: _hint == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(_hint!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppColors.warning,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600)),
                      ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _capture,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: _capturing ? null : AppColors.primaryGradient,
                    color: _capturing ? Colors.white24 : null,
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: _capturing
                        ? null
                        : [
                            BoxShadow(
                                color: AppColors.blue600.withValues(alpha: 0.45),
                                blurRadius: 20,
                                offset: Offset(0, 8))
                          ],
                  ),
                  child: Center(
                    child: _capturing
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.6, color: AppColors.white))
                        : Text(
                            _step < _steps.length - 1
                                ? 'Ambil Foto'
                                : 'Simpan Pendaftaran',
                            style: TextStyle(
                                color: AppColors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ],
    );
  }

  Widget _successView() {
    return Column(
      key: const ValueKey('success'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.elasticOut,
          builder: (context, value, child) =>
              Transform.scale(scale: value, child: child),
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.13),
                shape: BoxShape.circle),
            child:
                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 52),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Wajah Berhasil Didaftarkan!',
            style: TextStyle(
                color: AppColors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Text(
            '${widget.studentName} sekarang dapat melakukan absensi menggunakan Face ID.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 13,
                height: 1.5),
          ),
        ),
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Selesai'),
          ),
        ),
      ],
    );
  }
}
