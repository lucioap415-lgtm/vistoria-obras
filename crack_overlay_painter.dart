import 'package:flutter/material.dart';

class CrackBoxPainter extends CustomPainter {
  /// [cx, cy, width, height] normalizados entre 0.0 e 1.0.
  final List<double> box;
  final double confidence;

  CrackBoxPainter({required this.box, required this.confidence});

  @override
  void paint(Canvas canvas, Size size) {
    if (box.length < 4) return;
    final cx = box[0] * size.width;
    final cy = box[1] * size.height;
    final w = box[2] * size.width;
    final h = box[3] * size.height;
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: w.clamp(24.0, size.width).toDouble(),
      height: h.clamp(24.0, size.height).toDouble(),
    );
    final paintBox = Paint()
      ..color = Colors.redAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    canvas.drawRect(rect, paintBox);

    final textPainter = TextPainter(
      text: TextSpan(
        text: ' Fissura ${(confidence * 100).toStringAsFixed(0)}% ',
        style: const TextStyle(
          color: Colors.white,
          backgroundColor: Colors.redAccent,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelTop =
        (rect.top - textPainter.height).clamp(0.0, size.height - textPainter.height);
    textPainter.paint(canvas, Offset(rect.left, labelTop));
  }

  @override
  bool shouldRepaint(covariant CrackBoxPainter oldDelegate) =>
      oldDelegate.box != box || oldDelegate.confidence != confidence;
}
