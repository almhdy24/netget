import 'package:flutter/material.dart';
import '../../l10n/strings.dart';
import 'empty_state_view.dart';

class ThreadEmptyState extends StatelessWidget {
  const ThreadEmptyState({super.key, this.onAddPressed, this.onPasteUrl});

  final VoidCallback? onAddPressed;
  final ValueChanged<String>? onPasteUrl;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return EmptyStateView(
      illustration: SizedBox(
        width: 96,
        height: 72,
        child: CustomPaint(
          painter: _TrayPainter(Theme.of(context).colorScheme.primary),
        ),
      ),
      title: strings.queueEmpty,
      message: strings.noDownloadsDesc,
      buttonText: strings.addUrl,
      onButtonPressed: onAddPressed,
      onPasteUrl: onPasteUrl,
    );
  }
}

class _TrayPainter extends CustomPainter {
  const _TrayPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(8, 52)
        ..lineTo(20, 52)
        ..moveTo(76, 52)
        ..lineTo(88, 52)
        ..moveTo(14, 60)
        ..lineTo(20, 60)
        ..moveTo(76, 60)
        ..lineTo(82, 60)
        ..moveTo(26, 44)
        ..lineTo(26, 64)
        ..lineTo(70, 64)
        ..lineTo(70, 44)
        ..moveTo(48, 8)
        ..lineTo(48, 34)
        ..moveTo(38, 24)
        ..lineTo(48, 34)
        ..lineTo(58, 24),
      paint,
    );
  }

  @override
  bool shouldRepaint(_TrayPainter oldDelegate) => color != oldDelegate.color;
}
