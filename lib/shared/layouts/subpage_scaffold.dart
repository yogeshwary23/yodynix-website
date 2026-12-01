import 'package:flutter/material.dart';

import '../../core/constants/site_config.dart';
import '../../core/seo/page_meta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import 'back_bar.dart';
import 'site_footer.dart';
import 'site_header.dart';
import 'site_navbar.dart';

/// Page frame for routes other than the homepage (case studies, legal pages):
/// the same two-level sticky header, drawer and footer around scrollable
/// content, with a Back link to the page the visitor came from.
///
/// [description] becomes the page's meta description while it is the page
/// on top; without one the site's default description is used.
class SubpageScaffold extends StatelessWidget {
  const SubpageScaffold({super.key, required this.title, required this.child, this.description, this.noindex = false});

  final String title;
  final Widget child;
  final String? description;

  /// Asks search engines not to index the page (e.g. the 404 page).
  final bool noindex;

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      setPageMeta(title: '$title | YODYNIX', description: description ?? SiteConfig.metaDescription, noindex: noindex);
    }
    return Title(
      title: '$title | YODYNIX',
      color: AppColors.primary,
      child: Scaffold(
        endDrawer: context.useCompactNav ? const MobileNavDrawer() : null,
        body: SiteHeaderFrame(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const BackBar(), child, const SiteFooter()]),
          ),
        ),
      ),
    );
  }
}
