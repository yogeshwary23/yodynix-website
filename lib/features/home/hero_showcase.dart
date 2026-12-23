import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// One real client website in the hero: a genuine homepage screenshot
/// (WebP, 16:10) captured from the live site.
class ShowcaseProject {
  const ShowcaseProject({required this.name, required this.domain, required this.asset});

  final String name;

  /// Shown in the browser frame's address pill.
  final String domain;
  final String asset;

  String get semanticLabel => 'Homepage of the $name website';
}

const List<ShowcaseProject> heroShowcaseProjects = [
  ShowcaseProject(name: 'Bhairav Group', domain: 'bhairavgroup.com', asset: 'assets/images/hero/showcase_bhairav_group.webp'),
  ShowcaseProject(name: 'V-SEA', domain: 'v-sea.co.in', asset: 'assets/images/hero/showcase_v_sea.webp'),
  ShowcaseProject(name: 'Ample Pest Control', domain: 'teal-otter-d11061.netlify.app', asset: 'assets/images/hero/showcase_ample_pest_control.webp'),
];

/// The hero's right-hand side: one large browser window with two smaller ones
/// overlapping it, each showing a real homepage screenshot.
///
/// Built to stay light: static images, no particles or 3D. The windows drift
/// a few pixels with a single transform-only controller, which stops on
/// phones and whenever the system asks for reduced motion. Every frame has
/// a fixed aspect ratio, so nothing shifts while the images arrive. The main
/// image is requested immediately; the two secondary ones after the first
/// frame.
class HeroShowcase extends StatefulWidget {
  const HeroShowcase({super.key});

  @override
  State<HeroShowcase> createState() => _HeroShowcaseState();
}

class _HeroShowcaseState extends State<HeroShowcase> with SingleTickerProviderStateMixin {
  static const double _compactBelow = 560;

  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 10));
  bool _secondaryReady = false;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    // The two smaller previews wait for the first frame, so the main
    // screenshot and the headline get the bandwidth first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _secondaryReady = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(AssetImage(heroShowcaseProjects[0].asset), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  void _syncDrift(bool animate) {
    if (animate && !_drift.isAnimating) {
      _drift.repeat();
    } else if (!animate && _drift.isAnimating) {
      _drift.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final main = heroShowcaseProjects[0];
    final left = heroShowcaseProjects[1];
    final right = heroShowcaseProjects[2];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final compact = width < _compactBelow;
        _syncDrift(!compact && !MediaQuery.disableAnimationsOf(context));

        if (compact) {
          // Phones: the main window full width, the other two as a compact row.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LabelledFrame(project: main, width: width, priority: true, ready: true),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _LabelledFrame(project: left, width: (width - 14) / 2, ready: _secondaryReady)),
                  const SizedBox(width: 14),
                  Expanded(child: _LabelledFrame(project: right, width: (width - 14) / 2, ready: _secondaryReady)),
                ],
              ),
            ],
          );
        }

        final composition = _Composition(width: width);
        return SizedBox(
          width: width,
          height: composition.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _positioned(composition.left, left, _secondaryReady, phase: 0.0, amplitude: 5),
              _positioned(composition.main, main, true, phase: 0.33, amplitude: 4, priority: true),
              _positioned(composition.right, right, _secondaryReady, phase: 0.66, amplitude: 6),
            ],
          ),
        );
      },
    );
  }

  Widget _positioned(Rect rect, ShowcaseProject project, bool ready, {required double phase, required double amplitude, bool priority = false}) {
    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _drift,
          child: _LabelledFrame(project: project, width: rect.width, priority: priority, ready: ready),
          builder: (context, child) {
            final dy = _drift.isAnimating ? math.sin((_drift.value + phase) * math.pi * 2) * amplitude : 0.0;
            return Transform.translate(offset: Offset(0, dy), child: child);
          },
        ),
      ),
    );
  }
}

/// Where the three windows sit, as fractions of the composition's width.
class _Composition {
  _Composition({required double width}) {
    left = Rect.fromLTWH(0, 0, width * 0.46, 0);
    main = Rect.fromLTWH(width * 0.20, width * 0.19, width * 0.72, 0);
    right = Rect.fromLTWH(width * 0.54, width * 0.54, width * 0.46, 0);
    height = right.top + _BrowserFrame.heightFor(right.width) + 24;
  }

  late final Rect left;
  late final Rect main;
  late final Rect right;
  late final double height;
}

class _LabelledFrame extends StatelessWidget {
  const _LabelledFrame({required this.project, required this.width, required this.ready, this.priority = false});

  final ShowcaseProject project;
  final double width;
  final bool ready;
  final bool priority;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _BrowserFrame(project: project, width: width, ready: ready, priority: priority),
        Positioned(left: 14, bottom: -14, child: _NameChip(project.name)),
      ],
    );
  }
}

/// Floating project name.
class _NameChip extends StatelessWidget {
  const _NameChip(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.goldLine),
        boxShadow: [BoxShadow(color: AppColors.charcoal.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(color: AppColors.champagneGold, shape: BoxShape.circle),
              child: SizedBox(width: 6, height: 6),
            ),
            const SizedBox(width: 8),
            Text(
              name,
              style: AppTypography.body(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// A browser window: a slim chrome bar over a 16:10 screenshot.
class _BrowserFrame extends StatelessWidget {
  const _BrowserFrame({required this.project, required this.width, required this.ready, required this.priority});

  static const double imageAspect = 16 / 10;

  static double barHeight(double width) => (width * 0.07).clamp(20.0, 30.0);

  static double heightFor(double width) => barHeight(width) + width / imageAspect;

  final ShowcaseProject project;
  final double width;
  final bool ready;
  final bool priority;

  @override
  Widget build(BuildContext context) {
    final bar = barHeight(width);
    final radius = BorderRadius.circular(width > 400 ? 14 : 10);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        color: AppColors.platinum,
        border: Border.all(color: AppColors.platinumDeep.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(color: AppColors.charcoal.withValues(alpha: 0.16), blurRadius: 40, offset: const Offset(0, 22), spreadRadius: -8),
          BoxShadow(color: AppColors.charcoal.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: bar,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: bar * 0.45),
                child: Row(
                  children: [
                    for (final c in const [AppColors.platinumDeep, AppColors.softChampagne, AppColors.softGrey])
                      Padding(
                        padding: EdgeInsets.only(right: bar * 0.2),
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                          child: SizedBox(width: bar * 0.26, height: bar * 0.26),
                        ),
                      ),
                    SizedBox(width: bar * 0.2),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: AppColors.pearlWhite, borderRadius: BorderRadius.circular(999)),
                        child: SizedBox(
                          height: bar * 0.6,
                          child: Center(
                            child: Text(
                              project.domain,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.body(fontSize: (bar * 0.36).clamp(8.0, 11.0), color: AppColors.mutedInk, height: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AspectRatio(aspectRatio: imageAspect, child: ready ? _Screenshot(project: project, priority: priority) : const _Placeholder()),
          ],
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(color: AppColors.warmBeige);
}

class _Screenshot extends StatelessWidget {
  const _Screenshot({required this.project, required this.priority});

  final ShowcaseProject project;
  final bool priority;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: project.semanticLabel,
      child: ExcludeSemantics(
        child: Image.asset(
          project.asset,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          frameBuilder: (context, child, frame, sync) {
            if (sync) return child;
            return Stack(
              fit: StackFit.expand,
              children: [
                const _Placeholder(),
                AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: priority ? const Duration(milliseconds: 250) : const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  child: child,
                ),
              ],
            );
          },
          // A missing or broken screenshot leaves a quiet branded panel
          // instead of a broken-image icon.
          errorBuilder: (context, error, stack) => ColoredBox(
            color: AppColors.warmBeige,
            child: Center(
              child: Text(
                project.name,
                textAlign: TextAlign.center,
                style: AppTypography.display(fontSize: 16, color: AppColors.mutedInk, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
