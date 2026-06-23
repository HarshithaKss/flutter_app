import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/tflite_service.dart';
import '../theme/one_ui_theme.dart';
import 'result_screen.dart';

/// Camera screen — Samsung One UI dark theme live preview with classification.
class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  final TFLiteService tfliteService;

  const CameraScreen({
    super.key,
    required this.cameras,
    required this.tfliteService,
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isTakingPhoto = false;
  String? _errorMessage;
  int _selectedCameraIndex = 0;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera(_selectedCameraIndex);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(_selectedCameraIndex);
    }
  }

  Future<void> _initCamera(int index) async {
    if (widget.cameras.isEmpty) {
      setState(() => _errorMessage = 'No cameras available.');
      return;
    }

    final controller = CameraController(
      widget.cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      if (!mounted) return;
      await controller.setFlashMode(FlashMode.off);
      setState(() {
        _controller = controller;
        _isInitialized = true;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Camera error: ${e.toString()}';
        _isInitialized = false;
      });
    }
  }

  Future<void> _captureAndClassify() async {
    if (_controller == null || !_isInitialized || _isTakingPhoto) return;

    setState(() => _isTakingPhoto = true);
    HapticFeedback.mediumImpact();

    try {
      final XFile photo = await _controller!.takePicture();
      final bytes = await photo.readAsBytes();
      await _runInference(bytes);
    } catch (e) {
      _showError('Failed to capture image: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isTakingPhoto = false);
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      await _runInference(bytes);
    } catch (e) {
      _showError('Failed to pick image: ${e.toString()}');
    }
  }

  Future<void> _runInference(Uint8List imageBytes) async {
    final appState = context.read<AppState>();
    appState.setProcessing(true);

    try {
      final result = await widget.tfliteService.classify(imageBytes);
      appState.addResult(result);
      if (mounted) {
        Navigator.of(context).push(
          PageRouteBuilder(
            pageBuilder: (ctx, anim, secAnim) => ResultScreen(result: result),
            transitionsBuilder: (ctx, anim, secAnim, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 1.0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      }
    } catch (e) {
      _showError('Inference failed: ${e.toString()}');
    } finally {
      appState.setProcessing(false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: OneUITheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera Preview ─────────────────────────────────────────────
          _buildCameraPreview(),

          // ── Top Gradient Overlay ────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 160,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Status Bar Area ─────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGlassChip(
                  icon: Icons.camera,
                  label: 'PRISM Classifier',
                ),
                if (widget.cameras.length > 1)
                  _buildIconButton(
                    icon: Icons.flip_camera_android,
                    onTap: _switchCamera,
                    tooltip: 'Switch Camera',
                  ),
              ],
            ),
          ),

          // ── Focus Frame ─────────────────────────────────────────────────
          Center(child: _buildFocusFrame()),

          // ── Bottom Controls Overlay ─────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomControls(),
          ),

          // ── Processing Overlay ──────────────────────────────────────────
          Consumer<AppState>(
            builder: (ctx, state, _) {
              if (!state.isProcessing) return const SizedBox.shrink();
              return Container(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: OneUITheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: OneUITheme.divider),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 48,
                              height: 48,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: OneUITheme.primaryBlue,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Classifying...',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'On-device inference',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: OneUITheme.textTertiary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.camera_alt_outlined, size: 64, color: OneUITheme.textTertiary),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: OneUITheme.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _initCamera(_selectedCameraIndex),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized || _controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: OneUITheme.primaryBlue),
      );
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller!.value.previewSize!.height,
          height: _controller!.value.previewSize!.width,
          child: CameraPreview(_controller!),
        ),
      ),
    );
  }

  Widget _buildFocusFrame() {
    return SizedBox(
      width: 220,
      height: 220,
      child: CustomPaint(
        painter: _CornerFramePainter(color: OneUITheme.primaryBlue.withValues(alpha: 0.85)),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: EdgeInsets.only(
        left: 32,
        right: 32,
        bottom: MediaQuery.of(context).padding.bottom + 24,
        top: 24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black, Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Gallery button
          _buildIconButton(
            icon: Icons.photo_library_outlined,
            onTap: _pickFromGallery,
            tooltip: 'Gallery',
            size: 52,
          ),

          // Shutter button
          _buildShutterButton(),

          // Spacer to balance layout
          const SizedBox(width: 52),
        ],
      ),
    );
  }

  Widget _buildShutterButton() {
    return GestureDetector(
      onTap: _captureAndClassify,
      child: AnimatedScale(
        scale: _isTakingPhoto ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(
                color: OneUITheme.primaryBlue.withValues(alpha: 0.5),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Container(
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: OneUITheme.blueGradient,
            ),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 30),
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
    double size = 52,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: OneUITheme.glassFill,
            shape: BoxShape.circle,
            border: Border.all(color: OneUITheme.glassBorder),
          ),
          child: Icon(icon, color: Colors.white, size: size * 0.44),
        ),
      ),
    );
  }

  Widget _buildGlassChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: OneUITheme.glassFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: OneUITheme.glassBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: OneUITheme.accentBlue, size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _switchCamera() async {
    final nextIndex = (_selectedCameraIndex + 1) % widget.cameras.length;
    await _controller?.dispose();
    setState(() {
      _isInitialized = false;
      _selectedCameraIndex = nextIndex;
    });
    await _initCamera(nextIndex);
  }
}

/// Custom painter for the corner focus frame overlay.
class _CornerFramePainter extends CustomPainter {
  final Color color;
  _CornerFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    const radius = 12.0;

    // Top-left
    canvas.drawLine(
        const Offset(radius, 0), const Offset(cornerLen, 0), paint);
    canvas.drawLine(
        const Offset(0, radius), const Offset(0, cornerLen), paint);
    canvas.drawArc(
        const Rect.fromLTWH(0, 0, radius * 2, radius * 2),
        -3.14159, 3.14159 / 2, false, paint);

    // Top-right
    canvas.drawLine(
        Offset(size.width - cornerLen, 0), Offset(size.width - radius, 0), paint);
    canvas.drawLine(
        Offset(size.width, radius), Offset(size.width, cornerLen), paint);
    canvas.drawArc(
        Rect.fromLTWH(size.width - radius * 2, 0, radius * 2, radius * 2),
        -3.14159 / 2, 3.14159 / 2, false, paint);

    // Bottom-left
    canvas.drawLine(
        Offset(0, size.height - cornerLen), Offset(0, size.height - radius), paint);
    canvas.drawLine(
        Offset(radius, size.height), Offset(cornerLen, size.height), paint);
    canvas.drawArc(
        Rect.fromLTWH(0, size.height - radius * 2, radius * 2, radius * 2),
        3.14159 / 2, 3.14159 / 2, false, paint);

    // Bottom-right
    canvas.drawLine(
        Offset(size.width, size.height - cornerLen),
        Offset(size.width, size.height - radius), paint);
    canvas.drawLine(
        Offset(size.width - cornerLen, size.height),
        Offset(size.width - radius, size.height), paint);
    canvas.drawArc(
        Rect.fromLTWH(size.width - radius * 2, size.height - radius * 2,
            radius * 2, radius * 2),
        0, 3.14159 / 2, false, paint);
  }

  @override
  bool shouldRepaint(_CornerFramePainter oldDelegate) =>
      oldDelegate.color != color;
}
