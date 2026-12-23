import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/surface_tone.dart';
import '../../core/utils/responsive.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/section_widgets.dart';
import 'hero_slides.dart';

/// The homepage hero: a compact, full-width slider with one slide per
/// headline service. Each slide is a real photograph on a charcoal stage (see
/// `tool/render_scenes/hero_slides.js`) under a live headline and
/// description. It has no controls: slides change by themselves.
///
/// Built to stay light: still photos, no WebGL, no continuous motion. Slides
/// cross-fade and the text fades in; that is all. Only the first slide is
/// loaded up front, the next is fetched shortly after and later ones as they
/// come up. Autoplay pauses while the pointer is over the hero (and a swipe
/// still changes slide on touch screens), and is off entirely when the
/// system asks for reduced motion. The hero has a fixed height per
/// breakpoint, so slides never shift the page.
class HeroSlider extends StatefulWidget {
  const HeroSlider({super.key, required this.height});

  final double height;

  /// The height of the photo above the copy on phones and tablets.
  static double photoWindow(BuildContext context) => context.isMobile ? 250.0 : 320.0;

  @override
  State<HeroSlider> createState() => _HeroSliderState();
}

class _HeroSliderState extends State<HeroSlider> with SingleTickerProviderStateMixin {
  static const Duration _interval = Duration(seconds: 6);
  static const Color _stage = Color(0xFF141210);

  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  int _index = 0;
  bool _hovering = false;
  bool _reduceMotion = false;
  bool _started = false;
  final Set<int> _loaded = {0};
  Timer? _prefetch;
  Timer? _autoplay;

  @override
  void initState() {
    super.initState();
    // The second slide is requested once the first has had a moment.
    _prefetch = Timer(const Duration(milliseconds: 1500), () => _want(1));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _autoplay?.cancel();
      _enter.value = 1;
    } else if (!_started) {
      _started = true;
      _enter.forward();
      _restartAutoplay();
    }
  }

  @override
  void dispose() {
    _prefetch?.cancel();
    _autoplay?.cancel();
    _enter.dispose();
    super.dispose();
  }

  /// Counts the slide's time on screen from zero.
  void _restartAutoplay() {
    _autoplay?.cancel();
    if (_reduceMotion || _hovering) return;
    _autoplay = Timer(_interval, () => _go(_index + 1));
  }

  void _want(int i) {
    final n = heroSlides.length;
    final slide = (i % n + n) % n;
    if (!mounted || _loaded.contains(slide)) return;
    setState(() => _loaded.add(slide));
    // Fetch the picture now so it is ready when the slide arrives.
    final s = heroSlides[slide];
    precacheImage(AssetImage(context.isDesktop ? s.wideImage : s.tallImage), context, onError: (_, _) {});
  }

  void _go(int to) {
    final n = heroSlides.length;
    final next = (to % n + n) % n;
    setState(() {
      _index = next;
      _loaded.add(next);
    });
    _want(next + 1);
    if (_reduceMotion) return;
    _enter.forward(from: 0);
    _restartAutoplay();
  }

  void _setHover(bool hovering) {
    _hovering = hovering;
    if (hovering) {
      _autoplay?.cancel();
    } else {
      _restartAutoplay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;
    final mobile = context.isMobile;
    final slide = heroSlides[_index];
    final window = HeroSlider.photoWindow(context);

    return SurfaceTone(
      colors: SurfaceColors.dark,
      child: MouseRegion(
        onEnter: (_) => _setHover(true),
        onExit: (_) => _setHover(false),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 250) _go(_index + (v < 0 ? 1 : -1));
          },
          child: Semantics(
            container: true,
            label: 'Featured services',
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: ClipRect(
                child: ColoredBox(
                  color: _stage,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Photo layer: cross-fades between slides.
                      AnimatedSwitcher(
                        duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 700),
                        switchInCurve: Curves.easeInOut,
                        switchOutCurve: Curves.easeInOut,
                        child: _SlideImage(
                          key: ValueKey(_index),
                          slide: slide,
                          stacked: !desktop,
                          window: window,
                          loaded: _loaded.contains(_index),
                        ),
                      ),
                      // Copy.
                      Positioned.fill(
                        child: MaxWidth(
                          maxWidth: Breakpoints.heroMaxWidth,
                          child: Padding(
                            padding: EdgeInsets.only(top: desktop ? 0 : window - (mobile ? 8 : 4), bottom: desktop ? 0 : 20),
                            child: LayoutBuilder(
                              builder: (context, box) {
                                final limit = desktop ? 640.0 : 680.0;
                                final copyWidth = box.maxWidth < limit ? box.maxWidth : limit;
                                // If a slide's copy ever outgrows the space, it
                                // scales down instead of overflowing.
                                return SizedBox(
                                  width: box.maxWidth,
                                  height: box.maxHeight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: desktop ? Alignment.centerLeft : Alignment.topLeft,
                                    child: SizedBox(
                                      width: copyWidth,
                                      child: _SlideCopy(key: ValueKey(_index), slide: slide, enter: _enter),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One slide's backdrop.
class _SlideImage extends StatelessWidget {
  const _SlideImage({super.key, required this.slide, required this.stacked, required this.window, required this.loaded});

  final HeroSlide slide;

  /// Phones and tablets: the photo on top, the copy underneath it.
  final bool stacked;
  final double window;
  final bool loaded;

  static const Color _stage = Color(0xFF141210);

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.expand();
    if (!stacked) {
      return SizedBox.expand(
        child: _Picture(asset: slide.wideImage, label: slide.imageLabel, fit: BoxFit.cover, alignment: Alignment.centerRight),
      );
    }
    // The photo sits in a window above the copy and melts into the stage.
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: window,
          child: _Picture(asset: slide.tallImage, label: slide.imageLabel, fit: BoxFit.cover, alignment: Alignment.center),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: window - 100,
          height: 100,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00141210), _stage]),
            ),
          ),
        ),
      ],
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture({required this.asset, required this.label, required this.fit, this.alignment = Alignment.center});

  final String asset;
  final String label;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: Image.asset(
          asset,
          fit: fit,
          alignment: alignment,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (context, error, stack) => const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Eyebrow, headline and description, fading in one after another.
class _SlideCopy extends StatelessWidget {
  const _SlideCopy({super.key, required this.slide, required this.enter});

  final HeroSlide slide;
  final AnimationController enter;

  Widget _step(double begin, Widget child) {
    final curve = CurvedAnimation(parent: enter, curve: Interval(begin, (begin + 0.6).clamp(0.0, 1.0), curve: Curves.easeOut));
    return FadeTransition(opacity: curve, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final mobile = context.isMobile;
    final width = context.screenWidth;
    final size = context.responsive(mobile: (width * 0.085).clamp(28.0, 36.0), tablet: 44.0, desktop: (width * 0.031).clamp(38.0, 54.0));
    final style = AppTypography.display(fontSize: size, height: 1.08, fontWeight: FontWeight.w800, color: AppColors.pearlWhite, letterSpacing: -size * 0.024);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _step(
          0.0,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 32, height: 1.5, color: AppColors.goldTint),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  slide.eyebrow.toUpperCase(),
                  style: AppTypography.body(fontSize: mobile ? 12 : 13, fontWeight: FontWeight.w700, color: AppColors.goldTint, height: 1.3, letterSpacing: 2.2),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: mobile ? 10 : 16),
        _step(
          0.1,
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${slide.headlineLead} '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: GradientText(slide.headlineAccent, style: style, gradient: AppColors.metallicGoldText),
                  ),
                ],
              ),
              style: style,
            ),
          ),
        ),
        SizedBox(height: mobile ? 10 : 16),
        _step(
          0.25,
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Text(
              slide.description,
              style: AppTypography.body(
                fontSize: context.responsive(mobile: 14.5, tablet: 16.5, desktop: 17.5),
                height: 1.55,
                color: AppColors.mist,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
