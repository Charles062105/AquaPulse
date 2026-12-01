import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Outlined Material 3 button for "Continue with Google".
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isDisabled = false,
  });

  final VoidCallback? onPressed;
  final bool isDisabled;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: isDisabled ? null : onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTheme.cardWhite,
        foregroundColor: AppTheme.textDarkGray,
        side: const BorderSide(color: AppTheme.borderLight, width: 1.2),
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _GoogleLogoIcon(size: 20),
          SizedBox(width: 12),
          Text(
            'Continue with Google',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDarkGray,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleLogoIcon extends StatelessWidget {
  const _GoogleLogoIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final strokeWidth = size.width * 0.2;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Blue top-right & crossbar
    canvas.drawArc(rect, -0.25, 1.35, false, arcPaint(const Color(0xFF4285F4)));
    // Green bottom
    canvas.drawArc(rect, 1.1, 1.45, false, arcPaint(const Color(0xFF34A853)));
    // Yellow left-bottom
    canvas.drawArc(rect, 2.55, 1.15, false, arcPaint(const Color(0xFFFBBC05)));
    // Red top
    canvas.drawArc(rect, 3.7, 1.75, false, arcPaint(const Color(0xFFEA4335)));

    // Horizontal crossbar of the 'G'
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - strokeWidth / 2,
        radius - strokeWidth * 0.1,
        strokeWidth,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

