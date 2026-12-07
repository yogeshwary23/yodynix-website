import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/analytics/analytics.dart';
import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../services/link_service.dart';

/// Lays the floating WhatsApp button over every page. It is wired in once,
/// as the `MaterialApp.router` builder, so no page has to include it.
class WhatsAppOverlay extends StatelessWidget {
  const WhatsAppOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = context.isMobile;
    final insets = MediaQuery.paddingOf(context);
    // Phones keep the button small and tucked into the corner so it stays
    // clear of the content and the form buttons.
    final edge = compact ? 14.0 : 28.0;
    return Stack(
      children: [
        child,
        Positioned(
          right: edge + insets.right,
          bottom: edge + insets.bottom,
          child: WhatsAppButton(compact: compact),
        ),
      ],
    );
  }
}

class WhatsAppButton extends StatefulWidget {
  const WhatsAppButton({super.key, required this.compact});

  final bool compact;

  /// The official WhatsApp green.
  static const Color whatsappGreen = Color(0xFF25D366);
  static const Color whatsappGreenDeep = Color(0xFF1EBE5A);

  @override
  State<WhatsAppButton> createState() => _WhatsAppButtonState();
}

class _WhatsAppButtonState extends State<WhatsAppButton> with SingleTickerProviderStateMixin {
  bool _hover = false;

  /// Holds still for the first 1.4s so the page settles, then glides in over 0.65s.
  late final AnimationController _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 2050));

  @override
  void initState() {
    super.initState();
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _open() {
    trackEvent('click_whatsapp', {'placement': 'floating'});
    LinkService.whatsapp(ContactConfig.floatingWhatsappNumber, message: ContactConfig.floatingWhatsappMessage);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final compact = widget.compact;
    final iconSize = compact ? 52.0 : 56.0;
    final quick = reduced ? Duration.zero : const Duration(milliseconds: 220);

    final button = Semantics(
      button: true,
      link: true,
      label: 'Chat with YODYNIX on WhatsApp',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _open,
            customBorder: compact ? const CircleBorder() : const StadiumBorder(),
            hoverColor: Colors.transparent,
            child: AnimatedContainer(
              duration: quick,
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
              padding: compact ? EdgeInsets.zero : const EdgeInsets.fromLTRB(6, 6, 20, 6),
              decoration: BoxDecoration(
                color: compact ? null : AppColors.pearlWhite,
                shape: compact ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: compact ? null : BorderRadius.circular(40),
                border: compact ? null : Border.all(color: _hover ? AppColors.champagneGold : AppColors.goldLine, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: (_hover ? AppColors.champagneGold : AppColors.charcoal).withValues(alpha: _hover ? 0.32 : 0.18),
                    blurRadius: _hover ? 28 : 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: quick,
                    width: iconSize,
                    height: iconSize,
                    padding: EdgeInsets.all(iconSize * 0.2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _hover ? WhatsAppButton.whatsappGreenDeep : WhatsAppButton.whatsappGreen,
                      border: Border.all(color: compact ? AppColors.pearlWhite : AppColors.champagneGold, width: compact ? 2 : 1.5),
                    ),
                    child: const CustomPaint(painter: _WhatsAppGlyphPainter()),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 12),
                    Text(
                      'Chat with us',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.charcoal,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final progress = reduced
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(parent: _entrance, curve: const Interval(1400 / 2050, 1, curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) => Opacity(
        opacity: progress.value,
        child: Transform.translate(offset: Offset(0, (1 - progress.value) * 36), child: child),
      ),
      child: button,
    );
  }
}

/// WhatsApp's mark in white: a speech bubble with its tail at the lower left
/// around a telephone handset, drawn in code so no image or package is loaded.
class _WhatsAppGlyphPainter extends CustomPainter {
  const _WhatsAppGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(s / 2, s / 2);
    final stroke = s * 0.09;
    final r = s / 2 - stroke / 2;
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Bubble: a ring from the tail round the whole way back to it.
    const tailAngle = 2.3; // lower left, radians clockwise from 3 o'clock
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), tailAngle + 0.28, math.pi * 2 - 0.56, false, line);
    final tip = Offset(s * 0.03, s * 0.97);
    final from = c + Offset.fromDirection(tailAngle + 0.28, r);
    final to = c + Offset.fromDirection(tailAngle - 0.28, r);
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(to.dx, to.dy),
      line,
    );

    // Handset: a curved bar from the earpiece (top left) to the mouthpiece.
    final hand = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.15
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.35, s * 0.32)
        ..quadraticBezierTo(s * 0.33, s * 0.64, s * 0.67, s * 0.67),
      hand,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
