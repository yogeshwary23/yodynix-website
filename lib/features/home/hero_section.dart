import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import 'hero_slider.dart';
import 'hero_stats_bar.dart';

/// The homepage hero: the compact [HeroSlider] with the "Our Impact" card
/// directly beneath it. The slider's height is chosen so that, on a typical
/// laptop screen (1366x768), the whole card is visible without scrolling and
/// clear of the floating WhatsApp button in the corner; it is fixed per
/// screen size so the page never shifts as slides change.
class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  /// The navigation (information bar and menu) above the page content.
  static const double _desktopHeader = 146;

  /// The "Our Impact" card on desktop, with the gap above it.
  static const double _desktopCard = 196;
  static const double _gap = 28;

  /// Kept free under the card on desktop: the floating WhatsApp button's
  /// edge offset (28) and height (56), plus a little air, so the button never
  /// covers a figure.
  static const double _bottomMargin = 100;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final gap = context.responsive(mobile: 20.0, tablet: 24.0, desktop: _gap);
    final height = context.responsive(
      mobile: 520.0,
      tablet: 580.0,
      desktop: (screenHeight - _desktopHeader - _desktopCard - _gap - _bottomMargin).clamp(300.0, 480.0),
    );

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroSlider(height: height),
          SizedBox(height: gap),
          const MaxWidth(
            maxWidth: Breakpoints.heroMaxWidth,
            child: Reveal(delay: Duration(milliseconds: 150), child: HeroStatsBar()),
          ),
          SizedBox(height: context.responsive(mobile: 48.0, tablet: 56.0, desktop: 40.0)),
        ],
      ),
    );
  }
}
