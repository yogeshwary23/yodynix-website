import 'package:flutter/material.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/surface_tone.dart';

/// The official Yodynix logo (square, with its transparent background),
/// optionally followed by the brand name in text. The mark is shown exactly
/// as supplied, in its original blue and orange, on light and dark surfaces
/// alike: never recoloured, filtered or stretched.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.height = 44,
    this.showWordmark = SiteConfig.showWordmarkBesideLogo,
    this.showCategory = false,
  });

  final double height;
  final bool showWordmark;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    final logo = Image.asset(
      AssetPaths.logo,
      height: height,
      width: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'YODYNIX logo',
    );
    if (!showWordmark) return logo;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        SizedBox(width: height * 0.2),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _wordmark(tone.isDark ? tone.ink : null),
            if (showCategory) ...[
              SizedBox(height: height * 0.06),
              Text(
                'DIGITAL TECHNOLOGY COMPANY',
                style: AppTypography.body(
                  fontSize: height * 0.145,
                  fontWeight: FontWeight.w600,
                  letterSpacing: height * 0.05,
                  height: 1.2,
                  color: tone.isDark ? tone.muted : AppColors.logoCharcoal.withValues(alpha: 0.82),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// "YODYNIX" in [color] on dark bands; on light surfaces "YODY" in the
  /// logo's blue and "NIX" in its orange, under a soft sheen.
  Widget _wordmark(Color? color) {
    final style = AppTypography.display(
      fontSize: height * 0.5,
      fontWeight: FontWeight.w800,
      letterSpacing: height * 0.045,
      height: 1.05,
      color: color ?? AppColors.wordmarkBlue,
    );
    const name = SiteConfig.brandName;
    if (color != null) return Text(name, style: style);
    return ShaderMask(
      blendMode: BlendMode.modulate,
      shaderCallback: AppColors.wordmarkSheen.createShader,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: name.substring(0, 4), style: const TextStyle(color: AppColors.wordmarkBlue)),
            TextSpan(text: name.substring(4), style: const TextStyle(color: AppColors.wordmarkOrange)),
          ],
        ),
        style: style,
        semanticsLabel: name,
      ),
    );
  }
}
