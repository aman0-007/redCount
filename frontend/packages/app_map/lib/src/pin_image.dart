import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const _width = 40.0;
const _height = 50.0;

/// Draws a teardrop pin whose tip is at the bottom centre.
void paintPin(Canvas canvas, Size size, Color color, IconData? icon) {
  canvas
    ..save()
    ..scale(size.width / _width, size.height / _height);
  const center = Offset(_width / 2, 19);
  const radius = 16.0;
  final pin = Path()
    ..moveTo(_width / 2, _height - 3)
    ..cubicTo(17, 40, 4, 32, 4, 19)
    ..arcToPoint(
      const Offset(_width - 4, 19),
      radius: const Radius.circular(radius),
    )
    ..cubicTo(_width - 4, 32, 23, 40, _width / 2, _height - 3)
    ..close();
  canvas
    ..drawShadow(pin, Colors.black, 3, true)
    ..drawPath(pin, Paint()..color = color)
    ..drawPath(
      pin,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  if (icon == null) {
    canvas.drawCircle(center, 6, Paint()..color = Colors.white);
  } else {
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 19,
          color: Colors.white,
        ),
      ),
    )..layout();
    glyph.paint(
      canvas,
      center - Offset(glyph.width / 2, glyph.height / 2),
    );
    glyph.dispose();
  }
  canvas.restore();
}

/// The same pin as a PNG, [scale] times its normal size.
Future<Uint8List> pinImage(Color color, IconData icon, double scale) async {
  final size = Size(_width * scale, _height * scale);
  final recorder = ui.PictureRecorder();
  paintPin(Canvas(recorder), size, color, icon);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.ceil(), size.height.ceil());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

/// The pin as a widget, for the middle of the location picker.
class PinIcon extends StatelessWidget {
  const PinIcon({super.key, required this.color});

  static const size = Size(48, 60);

  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: size, painter: _PinPainter(color));
}

class _PinPainter extends CustomPainter {
  const _PinPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintPin(canvas, size, color, null);

  @override
  bool shouldRepaint(_PinPainter old) => old.color != color;
}
