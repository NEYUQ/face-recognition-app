import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'dart:ui' as ui;

/// Custom painter that draws a face bounding box overlay on the camera preview.
class FaceOverlayPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool isFrontCamera;

  FaceOverlayPainter({
    required this.faces,
    required this.imageSize,
    required this.rotation,
    this.isFrontCamera = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw the scanning guide oval
    _drawGuideOval(canvas, size);

    // Draw face bounding boxes
    for (final face in faces) {
      _drawFaceBoundingBox(canvas, size, face);
    }
  }

  void _drawGuideOval(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = faces.isEmpty
          ? Colors.white.withAlpha(77)
          : const Color(0xFF00E676).withAlpha(102)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final center = Offset(size.width / 2, size.height * 0.38);
    final ovalRect = Rect.fromCenter(
      center: center,
      width: size.width * 0.6,
      height: size.height * 0.42,
    );

    // Draw dashed oval
    final path = Path()..addOval(ovalRect);

    // Use dash effect
    final dashPaint = Paint()
      ..color = paint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      final totalLength = metric.length;
      const dashLength = 12.0;
      const gapLength = 8.0;
      double distance = 0;
      while (distance < totalLength) {
        final end = (distance + dashLength).clamp(0.0, totalLength);
        final extractedPath = metric.extractPath(distance, end);
        canvas.drawPath(extractedPath, dashPaint);
        distance += dashLength + gapLength;
      }
    }

    // Draw corner brackets
    if (faces.isNotEmpty) {
      _drawCornerBrackets(canvas, ovalRect, const Color(0xFF00E676));
    }
  }

  void _drawCornerBrackets(Canvas canvas, Rect rect, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const bracketLen = 30.0;
    final corners = [
      // Top-left
      [Offset(rect.left, rect.top + bracketLen), rect.topLeft, Offset(rect.left + bracketLen, rect.top)],
      // Top-right
      [Offset(rect.right - bracketLen, rect.top), rect.topRight, Offset(rect.right, rect.top + bracketLen)],
      // Bottom-left
      [Offset(rect.left, rect.bottom - bracketLen), rect.bottomLeft, Offset(rect.left + bracketLen, rect.bottom)],
      // Bottom-right
      [Offset(rect.right - bracketLen, rect.bottom), rect.bottomRight, Offset(rect.right, rect.bottom - bracketLen)],
    ];

    for (final corner in corners) {
      canvas.drawLine(corner[0], corner[1], paint);
      canvas.drawLine(corner[1], corner[2], paint);
    }
  }

  void _drawFaceBoundingBox(Canvas canvas, Size size, Face face) {
    final rect = _scaleRect(face.boundingBox, size);

    final paint = Paint()
      ..color = const Color(0xFF00E676)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Draw rounded rect
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      paint,
    );

    // Draw confidence label
    if (face.trackingId != null) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: 'Face ${face.trackingId}',
          style: const TextStyle(
            color: Color(0xFF00E676),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(rect.left, rect.top - 18));
    }
  }

  Rect _scaleRect(Rect rect, Size widgetSize) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;

    double left, top, right, bottom;

    if (isFrontCamera) {
      // Mirror horizontally for front camera
      left = widgetSize.width - rect.right * scaleX;
      right = widgetSize.width - rect.left * scaleX;
    } else {
      left = rect.left * scaleX;
      right = rect.right * scaleX;
    }
    top = rect.top * scaleY;
    bottom = rect.bottom * scaleY;

    return Rect.fromLTRB(left, top, right, bottom);
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) {
    return oldDelegate.faces != faces;
  }
}
