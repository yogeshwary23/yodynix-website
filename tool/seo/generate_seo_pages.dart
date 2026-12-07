// Writes seo/pages.js: a title, description and readable summary for every
// public page, which functions/_middleware.js puts into that page's HTML
// before Cloudflare sends it. Without it every URL (/careers, /services/...)
// starts out as the homepage's HTML, and search engines have to run the
// Flutter app to see what the page is about.
//
//   flutter test tool/seo/generate_seo_pages.dart
//
// Run it (and commit seo/pages.js) whenever site copy, services, projects or
// demos change. Run through `flutter test` because the content needs Flutter.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yodynix_website/core/routing/app_router.dart';
import 'package:yodynix_website/core/routing/app_routes.dart';
import 'package:yodynix_website/features/demos/demo_catalog.dart';
import 'package:yodynix_website/models/about_page.dart';
import 'package:yodynix_website/repositories/content/careers_content.dart';
import 'package:yodynix_website/repositories/content/pillar_pages_content.dart';
import 'package:yodynix_website/repositories/content/service_pages_content.dart';
import 'package:yodynix_website/repositories/content/services_content.dart';
import 'package:yodynix_website/repositories/content/work_content.dart';

import '../sitemap/sitemap_routes.dart';

String _esc(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// At most [max] characters, cut at a word boundary.
String _clip(String s, [int max = 158]) {
  final t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.length <= max) return t;
  final cut = t.substring(0, max);
  final space = cut.lastIndexOf(' ');
  return '${(space > 80 ? cut.substring(0, space) : cut).replaceAll(RegExp(r'[,;:.\s]+$'), '')}…';
}

class _Page {
  _Page(this.title, this.description, this.heading, {this.paragraphs = const [], this.points = const []});
  final String title;
  final String description;
  final String heading;
  final List<String> paragraphs;
  final List<String> points;

  Map<String, String> toJson(String route) => {
    'title': '$title | YODYNIX',
    'description': _clip(description),
    'body': [
      '<main>',
      '<h1>${_esc(heading)}</h1>',
      for (final p in paragraphs) '<p>${_esc(p)}</p>',
      if (points.isNotEmpty) '<ul>${[for (final p in points) '<li>${_esc(p)}</li>'].join()}</ul>',
      '<p><a href="/">YODYNIX home</a> · <a href="/services">Services</a> · '
          '<a href="/portfolio">Portfolio</a> · <a href="/careers">Careers</a></p>',
      '<p>Yashada Supreme, 8th Floor, Office No. 802, Moshi, Pune – 412105, Maharashtra, India. '
          'Phone: +91 97661 82320 · Email: hr@yodynix.it.com</p>',
      '<p>Please enable JavaScript to view the full website.</p>',
      '</main>',
    ].join('\n'),
  };
}

_Page? _pageFor(String route) {
  for (final about in AboutPage.values) {
    if (about.route == route) {
      return _Page(about.title, about.summary, about.title, paragraphs: [about.summary, about.highlight]);
    }
  }
  for (final pillar in PillarPagesContent.pages) {
    if (pillar.route == route) {
      return _Page(pillar.title, pillar.heroLead, pillar.heroHeading,
          paragraphs: [pillar.heroLead, pillar.offeringsLead]);
    }
  }
  for (final service in ServicesContent.services) {
    if (service.route == route) {
      final page = ServicePagesContent.of(service);
      return _Page(service.title, page.heroLead, page.heroHeading,
          paragraphs: [page.heroLead, ...page.overview], points: [...service.capabilities, ...page.idealFor]);
    }
  }
  for (final demo in DemoCatalog.demos) {
    if (demo.route == route) {
      final p = demo.project;
      return _Page('${p.name} Demo', 'A working demo by YODYNIX: ${p.summary}', '${p.name} — ${p.category} demo',
          paragraphs: [p.summary, p.overview], points: p.features);
    }
  }
  for (final work in WorkContent.projects) {
    if (work.caseStudyRoute == route) {
      return _Page(work.name, work.summary, work.name, paragraphs: [work.summary, '${work.category} · ${work.industry}']);
    }
  }
  if (route.startsWith(AppRoutes.projectPrefix)) {
    final p = ServicePagesContent.projectBySlug(route.substring(AppRoutes.projectPrefix.length));
    if (p != null) {
      return _Page(p.name, p.summary, '${p.name} — ${p.category}', paragraphs: [p.summary, p.overview], points: p.features);
    }
  }
  return switch (route) {
    AppRoutes.services => _Page(
      'Services',
      'YODYNIX services in Moshi, Pune: ${[for (final s in ServicesContent.services) s.title].join(', ')}.',
      'Our Services',
      points: [for (final s in ServicesContent.services) '${s.title}: ${s.summary}'],
    ),
    AppRoutes.portfolio => _Page('Portfolio', WorkContent.lead, WorkContent.heading,
        paragraphs: [WorkContent.lead], points: [for (final w in WorkContent.projects) '${w.name}: ${w.summary}']),
    AppRoutes.careers => _Page(
      'Careers',
      'Jobs and internships at YODYNIX, Moshi, Pune: ${[for (final o in CareersContent.allOpenings) o.title].join(', ')}.',
      'Careers at YODYNIX',
      points: [for (final o in CareersContent.allOpenings) o.title],
    ),
    AppRoutes.expertise => _Page('Expertise',
        'YODYNIX expertise in AI solutions, automation and modern web and mobile technology, from Moshi, Pune.',
        'Our Expertise', points: [for (final s in ServicesContent.services) s.title]),
    AppRoutes.industries => _Page('Industries',
        'The industries YODYNIX builds websites, apps, software and AI solutions for, from Moshi, Pune.',
        'Industries We Serve'),
    AppRoutes.privacy => _Page('Privacy Policy', 'How YODYNIX collects, uses and protects your information.', 'Privacy Policy'),
    AppRoutes.terms => _Page('Terms & Conditions', 'The terms and conditions for using the YODYNIX website and services.',
        'Terms & Conditions'),
    _ => null,
  };
}

void main() {
  test('write seo/pages.js', () {
    final pages = <String, Map<String, String>>{};
    for (final route in publicRoutes()) {
      if (route == AppRoutes.home) continue; // web/index.html already describes the homepage.
      final page = _pageFor(route);
      expect(page, isNotNull, reason: '$route has no SEO copy; add it to tool/seo/generate_seo_pages.dart');
      expect(AppRouter.pageTitle(route), isNotNull, reason: route);
      pages[route] = page!.toJson(route);
    }
    Directory('seo').createSync();
    File('seo/pages.js').writeAsStringSync(
      '// Generated by tool/seo/generate_seo_pages.dart; do not edit by hand.\n'
      'export default ${const JsonEncoder.withIndent('  ').convert(pages)};\n',
    );
    // ignore: avoid_print
    print('seo/pages.js: ${pages.length} pages');
  });
}
