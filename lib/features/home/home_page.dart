import 'package:flutter/material.dart';

import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../models/site_section.dart';
import '../../providers/section_navigator.dart';
import '../../shared/layouts/site_footer.dart';
import '../../shared/layouts/site_header.dart';
import '../../shared/layouts/site_navbar.dart';
import '../contact/contact_section.dart';
import 'hero_section.dart';
import 'intro_section.dart';
import 'why_choose_section.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// Browser tab title; restored by the app's navigator observer whenever
  /// navigation returns to the homepage.
  static const String documentTitle = '${SiteConfig.brandName} | ${SiteConfig.tagline}';

  static const Map<SiteSection, Widget> _sections = {
    SiteSection.home: HeroSection(),
    SiteSection.intro: IntroSection(),
    SiteSection.whyChoose: WhyChooseSection(),
    SiteSection.contact: ContactSection(),
  };

  @override
  Widget build(BuildContext context) {
    final nav = SectionNavigatorScope.read(context);
    return Title(
      title: documentTitle,
      color: AppColors.primary,
      child: Scaffold(
        endDrawer: context.useCompactNav ? const MobileNavDrawer() : null,
        body: SiteHeaderFrame(
          child: SingleChildScrollView(
            controller: nav.scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyedSubtree(key: nav.keyFor(SiteSection.home), child: _sections[SiteSection.home]!),
                _AfterFirstFrame(
                  children: [
                    for (final MapEntry(key: section, value: child) in _sections.entries)
                      if (section != SiteSection.home) KeyedSubtree(key: nav.keyFor(section), child: child),
                    const SiteFooter(),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sections below the hero, built one frame after it. The first frame
/// then lays out only the navigation and the hero, so it reaches the screen
/// sooner and the hero's image is requested before the photos further down.
/// Section links (e.g. `/contact`) still land: the homepage navigator retries
/// for several frames until the section exists.
class _AfterFirstFrame extends StatefulWidget {
  const _AfterFirstFrame({required this.children});

  final List<Widget> children;

  @override
  State<_AfterFirstFrame> createState() => _AfterFirstFrameState();
}

class _AfterFirstFrameState extends State<_AfterFirstFrame> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.children);
  }
}
