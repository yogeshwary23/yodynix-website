import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/surface_tone.dart';
import '../../core/utils/responsive.dart';
import '../../providers/section_navigator.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import 'hero_showcase.dart';
import 'hero_stats_bar.dart';

/// The homepage hero: the brand message and calls to action on the left, and
/// real client websites in browser mock-ups on the right ([HeroShowcase]).
/// The background is a static pearl-to-beige wash: no 3D scene, particles or
/// per-frame painting, so the first screen is quick to load and cheap to run.
class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  static const String headlineLead = 'Technology That Moves Your Business ';
  static const String headlineAccent = 'Forward.';
  static const String description =
      'We design and develop digital experiences, intelligent software and business solutions that help brands grow.';
  static const List<String> services = ['Website Development', 'Mobile Applications', 'Custom Software', 'ERP', 'AI Solutions'];

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;

    final showcase = Reveal(
      delay: const Duration(milliseconds: 120),
      offset: 20,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: desktop ? 720 : 640),
          child: const HeroShowcase(),
        ),
      ),
    );

    return SurfaceTone(
      colors: SurfaceColors.light,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.pearlWhite, AppColors.ivoryLight],
          ),
        ),
        child: Stack(
          children: [
            // One static, soft champagne glow behind the showcase.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: desktop ? const Alignment(0.62, -0.1) : const Alignment(0.0, 0.1),
                      radius: desktop ? 0.7 : 0.9,
                      colors: [AppColors.softChampagne.withValues(alpha: 0.34), AppColors.softChampagne.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: context.responsive(mobile: 36.0, tablet: 52.0, desktop: 48.0)),
                MaxWidth(
                  maxWidth: Breakpoints.heroMaxWidth,
                  child: desktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Expanded(flex: 9, child: _HeroCopy()),
                            const SizedBox(width: 40),
                            Expanded(flex: 11, child: showcase),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _HeroCopy(),
                            SizedBox(height: context.responsive(mobile: 40.0, tablet: 56.0, desktop: 56.0)),
                            showcase,
                          ],
                        ),
                ),
                SizedBox(height: context.responsive(mobile: 48.0, tablet: 56.0, desktop: 56.0)),
                const MaxWidth(
                  maxWidth: Breakpoints.heroMaxWidth,
                  child: Reveal(delay: Duration(milliseconds: 240), child: HeroStatsBar()),
                ),
                SizedBox(height: context.responsive(mobile: 40.0, tablet: 56.0, desktop: 64.0)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy();

  @override
  Widget build(BuildContext context) {
    final nav = SectionNavigatorScope.read(context);
    final tone = context.tone;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Sized from the column so the headline wraps into balanced lines.
        final size = (constraints.maxWidth * 0.098).clamp(34.0, 66.0);
        final style = AppTypography.display(
          fontSize: size,
          height: 1.08,
          fontWeight: FontWeight.w800,
          color: tone.ink,
          letterSpacing: -size * 0.022,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Reveal(
              child: Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: HeroSection.headlineLead),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: GradientText(HeroSection.headlineAccent, style: style, gradient: AppColors.metallicGoldText),
                      ),
                    ],
                  ),
                  style: style,
                ),
              ),
            ),
            SizedBox(height: size * 0.4),
            Reveal(
              delay: const Duration(milliseconds: 80),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Text(
                  HeroSection.description,
                  style: AppTypography.body(
                    fontSize: context.responsive(mobile: 16.5, tablet: 18.0, desktop: 19.0),
                    height: 1.6,
                    color: tone.body,
                  ),
                ),
              ),
            ),
            SizedBox(height: context.responsive(mobile: 20.0, desktop: 24.0)),
            Reveal(delay: const Duration(milliseconds: 140), child: const _ServiceLine()),
            SizedBox(height: context.responsive(mobile: 28.0, desktop: 36.0)),
            Reveal(
              delay: const Duration(milliseconds: 200),
              child: Wrap(
                spacing: 20,
                runSpacing: 14,
                children: [
                  PrimaryButton(
                    label: 'Explore Our Work',
                    size: ButtonSize.large,
                    onPressed: () => openSitePage(context, SitePage.portfolio),
                  ),
                  SecondaryButton(
                    label: 'Start a Project',
                    size: ButtonSize.large,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => nav.startEnquiry(),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// "Website Development | Mobile Applications | Custom Software | ERP | AI Solutions"
class _ServiceLine extends StatelessWidget {
  const _ServiceLine();

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.body(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.goldInk, height: 1.3);
    return Semantics(
      label: HeroSection.services.join(', '),
      child: ExcludeSemantics(
        child: Wrap(
          spacing: 22,
          runSpacing: 8,
          children: [
            for (final service in HeroSection.services)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.champagneGold, shape: BoxShape.circle),
                    child: SizedBox(width: 5, height: 5),
                  ),
                  const SizedBox(width: 8),
                  Text(service, style: style),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
