import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays a cropped illustration from the existing homepage template image.
/// The source artwork remains a single bundled asset; no duplicate image files
/// are required.
class TemplateCropIcon extends StatelessWidget {
  final Rect sourceRect;

  const TemplateCropIcon({
    super.key,
    required this.sourceRect,
  });

  static Future<ui.Image>? _imageFuture;

  static Future<ui.Image> _loadImage() async {
    final data = await rootBundle.load(
      'assets/file_000000007ba09211ab29c13edc79ed5d.png',
    );
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  @override
  Widget build(BuildContext context) {
    _imageFuture ??= _loadImage();
    return FutureBuilder<ui.Image>(
      future: _imageFuture,
      builder: (context, snapshot) {
        final image = snapshot.data;
        if (image == null) return const SizedBox.expand();
        return CustomPaint(
          painter: _TemplateCropPainter(image, sourceRect),
          size: Size.infinite,
        );
      },
    );
  }
}

class _TemplateCropPainter extends CustomPainter {
  final ui.Image image;
  final Rect sourceRect;

  const _TemplateCropPainter(this.image, this.sourceRect);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || sourceRect.isEmpty) return;
    final scale = math.min(
      size.width / sourceRect.width,
      size.height / sourceRect.height,
    );
    final destinationSize = Size(
      sourceRect.width * scale,
      sourceRect.height * scale,
    );
    final destination = Rect.fromLTWH(
      (size.width - destinationSize.width) / 2,
      (size.height - destinationSize.height) / 2,
      destinationSize.width,
      destinationSize.height,
    );
    canvas.drawImageRect(
      image,
      sourceRect,
      destination,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(covariant _TemplateCropPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.sourceRect != sourceRect;
}
