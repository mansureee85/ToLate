import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../app/app_colors.dart';
import '../localization/app_localizations.dart';

/// Pure-Flutter in-app Photo Cropper & Rotator supporting:
/// - 1:1 circular crop for Profile Photos
/// - 16:9 rectangular crop for Cover Photos
/// - 90° Rotate Left / Rotate Right, Pinch-to-Zoom, Drag-to-Pan, and Reset
class ImageCropperScreen extends StatefulWidget {
  final Uint8List imageBytes;
  final double aspectRatio;
  final bool isCircle;
  final String title;

  const ImageCropperScreen({
    super.key,
    required this.imageBytes,
    required this.aspectRatio,
    this.isCircle = false,
    this.title = 'ছবি ক্রপ ও রোটেট করুন',
  });

  static Future<Uint8List?> crop(
    BuildContext context, {
    required Uint8List imageBytes,
    required double aspectRatio,
    bool isCircle = false,
    String title = 'ছবি ক্রপ ও রোটেট করুন',
  }) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ImageCropperScreen(
          imageBytes: imageBytes,
          aspectRatio: aspectRatio,
          isCircle: isCircle,
          title: title,
        ),
      ),
    );
  }

  @override
  State<ImageCropperScreen> createState() => _ImageCropperScreenState();
}

class _ImageCropperScreenState extends State<ImageCropperScreen> {
  final GlobalKey _cropBoundaryKey = GlobalKey();
  final TransformationController _transformController = TransformationController();

  int _quarterTurns = 0;
  bool _isProcessing = false;
  double? _naturalWidth;
  double? _naturalHeight;
  bool _centeredInitial = false;

  @override
  void initState() {
    super.initState();
    _decodeImageDimensions();
  }

  Future<void> _decodeImageDimensions() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      if (mounted) {
        setState(() {
          _naturalWidth = frame.image.width.toDouble();
          _naturalHeight = frame.image.height.toDouble();
          _centeredInitial = false;
        });
      }
      frame.image.dispose();
    } catch (_) {}
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _rotateLeft() {
    setState(() {
      _quarterTurns = (_quarterTurns - 1) % 4;
      _centeredInitial = false;
      _transformController.value = Matrix4.identity();
    });
  }

  void _rotateRight() {
    setState(() {
      _quarterTurns = (_quarterTurns + 1) % 4;
      _centeredInitial = false;
      _transformController.value = Matrix4.identity();
    });
  }

  void _resetTransform() {
    setState(() {
      _quarterTurns = 0;
      _centeredInitial = false;
      _transformController.value = Matrix4.identity();
    });
  }

  Future<void> _confirmCrop() async {
    setState(() => _isProcessing = true);
    try {
      // Allow UI frame to settle before capturing
      await Future.delayed(const Duration(milliseconds: 30));
      final boundary = _cropBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.of(context).pop(widget.imageBytes);
        return;
      }

      double ratio = widget.isCircle ? 0.95 : 1.05;
      Uint8List? bytes;
      for (int attempt = 0; attempt < 3; attempt++) {
        final ui.Image image = await boundary.toImage(pixelRatio: ratio);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        bytes = byteData?.buffer.asUint8List();
        if (bytes == null || bytes.length <= 240000) break;
        ratio *= 0.72;
      }

      if (mounted) {
        Navigator.of(context).pop(bytes ?? widget.imageBytes);
      }
    } catch (_) {
      if (mounted) {
        Navigator.of(context).pop(widget.imageBytes);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final frameWidth = widget.isCircle
        ? (screenWidth - 48).clamp(220.0, 340.0)
        : (screenWidth - 24).clamp(260.0, 520.0);
    final frameHeight = frameWidth / widget.aspectRatio;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: _isProcessing ? null : _confirmCrop,
            child: _isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    context.tr('ক্রপ করুন', 'Crop'),
                    style: const TextStyle(
                      color: AppColors.primaryLight,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              context.tr(
                'আঙুল দিয়ে জুম ও সরিয়ে ফ্রেমের ভেতরে ছবিটি ঠিকমতো বসান',
                'Pinch to zoom and drag to align the photo inside the frame',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: frameWidth,
                height: frameHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Actual captured crop region (full natural image inside constrained: false InteractiveViewer)
                    RepaintBoundary(
                      key: _cropBoundaryKey,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          widget.isCircle ? frameWidth / 2 : 10,
                        ),
                        child: Container(
                          color: Colors.black,
                          child: Builder(
                            builder: (ctx) {
                              final imgW = _naturalWidth ?? frameWidth;
                              final imgH = _naturalHeight ?? frameHeight;
                              final isRotated = _quarterTurns.isOdd;
                              final effW = isRotated ? imgH : imgW;
                              final effH = isRotated ? imgW : imgH;

                              // Scale full image so it covers the frame without pre-clipping any edge
                              final scaleX = frameWidth / effW;
                              final scaleY = frameHeight / effH;
                              final coverScale = scaleX > scaleY ? scaleX : scaleY;
                              final displayW = effW * coverScale;
                              final displayH = effH * coverScale;

                              if (!_centeredInitial && _naturalWidth != null) {
                                _centeredInitial = true;
                                final dx = -(displayW - frameWidth) / 2;
                                final dy = -(displayH - frameHeight) / 2;
                                _transformController.value =
                                    Matrix4.translationValues(dx, dy, 0);
                              }

                              return InteractiveViewer(
                                transformationController: _transformController,
                                constrained: false,
                                minScale: 0.45,
                                maxScale: 4.5,
                                boundaryMargin: EdgeInsets.symmetric(
                                  horizontal: displayW,
                                  vertical: displayH,
                                ),
                                child: SizedBox(
                                  width: displayW,
                                  height: displayH,
                                  child: RotatedBox(
                                    quarterTurns: _quarterTurns,
                                    child: Image.memory(
                                      widget.imageBytes,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    // Crisp frame outline guide (not captured inside RepaintBoundary)
                    IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: widget.isCircle
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          borderRadius: widget.isCircle
                              ? null
                              : BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.9),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Rotate & Reset Toolbar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                border: const Border(top: BorderSide(color: Colors.white12)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ToolAction(
                        icon: Icons.rotate_left_rounded,
                        label: context.tr('বামে ঘোরান', 'Rotate Left'),
                        onTap: _isProcessing ? null : _rotateLeft,
                      ),
                      _ToolAction(
                        icon: Icons.rotate_right_rounded,
                        label: context.tr('ডানে ঘোরান', 'Rotate Right'),
                        onTap: _isProcessing ? null : _rotateRight,
                      ),
                      _ToolAction(
                        icon: Icons.refresh_rounded,
                        label: context.tr('রিসেট', 'Reset'),
                        onTap: _isProcessing ? null : _resetTransform,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: Text(
                        context.tr('ক্রপ ও সেট করুন', 'Crop & Apply'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      onPressed: _isProcessing ? null : _confirmCrop,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ToolAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}
