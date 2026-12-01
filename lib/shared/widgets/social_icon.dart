import 'package:flutter/material.dart';

import '../../models/social_link.dart';
import 'brand_glyphs.dart';

/// A social platform's official mark in its own colours: Instagram's white
/// camera on its gradient tile, Facebook's white "f" on its blue circle and
/// LinkedIn's white "in" on its blue tile. The glyphs are the official
/// outlines (brand_glyphs.dart), drawn in code, so no icon package or image
/// is loaded. Platforms without a mark fall back to [SocialPlatform.icon].
class BrandSocialIcon extends StatelessWidget {
  const BrandSocialIcon(this.platform, {super.key, required this.size});

  final SocialPlatform platform;
  final double size;

  /// Official brand colours.
  static const Color facebookBlue = Color(0xFF0866FF);
  static const Color linkedinBlue = Color(0xFF0A66C2);

  @override
  Widget build(BuildContext context) {
    final painter = switch (platform) {
      SocialPlatform.instagram => const BrandGlyphPainter.instagram(),
      SocialPlatform.facebook => const BrandGlyphPainter.facebook(),
      SocialPlatform.linkedin => const BrandGlyphPainter.linkedin(),
      _ => null,
    };
    if (painter == null) return Icon(platform.icon, size: size);
    return SizedBox.square(dimension: size, child: CustomPaint(painter: painter));
  }
}

/// Paints one official mark at the painter's size.
class BrandGlyphPainter extends CustomPainter {
  const BrandGlyphPainter.instagram() : platform = SocialPlatform.instagram;
  const BrandGlyphPainter.facebook() : platform = SocialPlatform.facebook;
  const BrandGlyphPainter.linkedin() : platform = SocialPlatform.linkedin;

  final SocialPlatform platform;

  /// Instagram's gradient, rising from its yellow corner at the bottom left
  /// through orange and pink to purple and blue.
  static const RadialGradient _instagramGradient = RadialGradient(
    center: Alignment(-0.6, 1.1),
    radius: 1.6,
    colors: [Color(0xFFFFDC80), Color(0xFFFCAF45), Color(0xFFF77737), Color(0xFFE1306C), Color(0xFFC13584), Color(0xFF833AB4), Color(0xFF5851DB)],
    stops: [0, 0.12, 0.28, 0.5, 0.65, 0.82, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final bounds = Offset.zero & Size.square(s);
    switch (platform) {
      case SocialPlatform.instagram:
        // White glyph at about two thirds of the tile, centred.
        canvas.drawRRect(
          RRect.fromRectAndRadius(bounds, Radius.circular(s * 0.27)),
          Paint()..shader = _instagramGradient.createShader(bounds),
        );
        final inset = s * 0.19;
        _glyph(canvas, instagramGlyph, Offset(inset, inset), s - 2 * inset, Colors.white);
      case SocialPlatform.facebook:
        // The glyph is the blue circle with the "f" cut out of it; white
        // behind it shows through as the letter.
        canvas.drawCircle(Offset(s / 2, s * 12.044 / 24), s * 0.47, Paint()..color = Colors.white);
        _glyph(canvas, facebookGlyph, Offset.zero, s, BrandSocialIcon.facebookBlue);
      case SocialPlatform.linkedin:
        // The glyph is the blue tile with "in" cut out; white shows through.
        canvas.drawRect(bounds.deflate(s * 0.06), Paint()..color = Colors.white);
        _glyph(canvas, linkedinGlyph, Offset.zero, s, BrandSocialIcon.linkedinBlue);
      default:
    }
  }

  /// Draws [ops] (a 24 x 24 outline) scaled to [extent] at [origin].
  static void _glyph(Canvas canvas, List<double> ops, Offset origin, double extent, Color color) {
    final k = extent / 24;
    double x(double v) => origin.dx + v * k;
    double y(double v) => origin.dy + v * k;
    final path = Path();
    var i = 0;
    while (i < ops.length) {
      switch (ops[i].toInt()) {
        case 0:
          path.moveTo(x(ops[i + 1]), y(ops[i + 2]));
          i += 3;
        case 1:
          path.lineTo(x(ops[i + 1]), y(ops[i + 2]));
          i += 3;
        case 2:
          path.cubicTo(x(ops[i + 1]), y(ops[i + 2]), x(ops[i + 3]), y(ops[i + 4]), x(ops[i + 5]), y(ops[i + 6]));
          i += 7;
        default:
          path.close();
          i += 1;
      }
    }
    canvas.drawPath(path, Paint()..color = color..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(BrandGlyphPainter oldDelegate) => oldDelegate.platform != platform;
}
