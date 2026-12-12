import 'package:flutter/material.dart';
import '../../core/theme.dart';

class NetGetMark extends StatelessWidget {
  const NetGetMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const ColoredBox(
      color: NetGetTheme.brandNavy,
      child: Padding(
        padding: EdgeInsets.all(4),
        child: CustomPaint(painter: _MarkPainter()),
      ),
    ),
  );
}

// Same geometry as the adaptive icon, without decoding an image at startup.
class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    canvas.drawPath(
      Path()
        ..moveTo(6, 4)
        ..lineTo(12, 4)
        ..lineTo(12, 13)
        ..lineTo(24, 25)
        ..lineTo(36, 13)
        ..lineTo(36, 4)
        ..lineTo(42, 4)
        ..lineTo(42, 16)
        ..lineTo(24, 34)
        ..lineTo(6, 16)
        ..close(),
      Paint()..color = NetGetTheme.brandCyan,
    );
    canvas.drawPath(
      Path()
        ..moveTo(6, 29)
        ..lineTo(12, 29)
        ..lineTo(12, 38)
        ..lineTo(36, 38)
        ..lineTo(36, 29)
        ..lineTo(42, 29)
        ..lineTo(42, 44)
        ..lineTo(6, 44)
        ..close(),
      Paint()..color = NetGetTheme.brandWhite,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
