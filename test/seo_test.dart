import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/core/constants/asset_paths.dart';
import 'package:yodynix_website/core/constants/site_config.dart';
import 'package:yodynix_website/core/routing/app_router.dart';
import 'package:yodynix_website/core/routing/app_routes.dart';
import 'package:yodynix_website/features/home/home_page.dart';
import 'package:yodynix_website/app/yodynix_app.dart';
import 'package:yodynix_website/repositories/content/careers_content.dart';
import 'package:yodynix_website/repositories/content/services_content.dart';
import 'package:yodynix_website/services/asset_registry.dart';
import 'package:yodynix_website/shared/widgets/cards.dart';
import 'package:yodynix_website/shared/widgets/social_icon.dart';

import '../tool/sitemap/sitemap_routes.dart';

/// Width and height of a PNG file.
(int, int) pngSize(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

/// Shares of a PNG's opaque, coloured pixels that are the logo's vivid blue
/// (hue 190–250°) and vivid orange (hue 0–50°). Grey, charcoal and the muted
/// champagne gold of the retired recoloured variants count as neither.
Future<(double, double)> brandColourShares(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var blue = 0, orange = 0, opaque = 0;
  for (var i = 0; i < rgba.lengthInBytes; i += 4) {
    if (rgba.getUint8(i + 3) < 200) continue;
    final colour = HSVColor.fromColor(Color.fromARGB(255, rgba.getUint8(i), rgba.getUint8(i + 1), rgba.getUint8(i + 2)));
    // Near-white edges and highlights are not part of either colour.
    if (colour.value > 0.92 && colour.saturation < 0.15) continue;
    opaque++;
    if (colour.saturation < 0.6 || colour.value < 0.25) continue;
    if (colour.hue >= 190 && colour.hue <= 250) blue++;
    if (colour.hue <= 50) orange++;
  }
  image.dispose();
  return (blue / opaque, orange / opaque);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final indexHtml = File('web/index.html').readAsStringSync();

  String? meta(String attr, String name) =>
      RegExp('<meta $attr="${RegExp.escape(name)}" content="([^"]*)"').firstMatch(indexHtml)?.group(1);

  group('sitemap.xml', () {
    final xml = File('web/sitemap.xml').readAsStringSync();
    final locs = [for (final m in RegExp(r'<loc>([^<]+)</loc>').allMatches(xml)) m.group(1)!];

    test('is a sitemaps.org urlset with a dated entry per URL', () {
      expect(xml, startsWith('<?xml version="1.0" encoding="UTF-8"?>'));
      expect(xml, contains('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'));
      expect(xml.trimRight(), endsWith('</urlset>'));
      expect('<url>'.allMatches(xml).length, locs.length);
      expect(RegExp(r'<lastmod>\d{4}-\d{2}-\d{2}</lastmod>').allMatches(xml).length, locs.length);
    });

    test('lists the homepage, and only absolute URLs of real pages on the site', () {
      expect(locs, contains('$siteOrigin/'));
      expect(locs.toSet(), hasLength(locs.length), reason: 'no duplicates');
      for (final loc in locs) {
        expect(loc, startsWith('$siteOrigin/'), reason: loc);
        final route = loc.substring(siteOrigin.length);
        expect(AppRouter.pageTitle(route), isNotNull, reason: '$route must open a real page');
      }
    });

    test('the full route list (for clean URLs) holds each real page once, under its own route', () {
      final routes = publicRoutes();
      expect(routes.toSet(), hasLength(routes.length), reason: 'no duplicates');
      for (final route in routes) {
        expect(AppRouter.pageTitle(route), isNotNull, reason: route);
        expect(AppRoutes.resolve(route), route, reason: '$route must not be an alias');
      }
      expect(routes, containsAll([AppRoutes.home, AppRoutes.careers, AppRoutes.services, AppRoutes.portfolio]));
    });
  });

  test('robots.txt allows crawling and points at the sitemap', () {
    final robots = File('web/robots.txt').readAsLinesSync().map((l) => l.trim()).toList();
    expect(robots, contains('User-agent: *'));
    expect(robots, contains('Allow: /'));
    expect(robots.where((l) => l.toLowerCase().startsWith('disallow:') && l.substring(9).trim().isNotEmpty), isEmpty);
    expect(robots, contains('Sitemap: $siteOrigin/sitemap.xml'));
  });

  group('structured data', () {
    final blocks = RegExp(r'<script type="application/ld\+json">([\s\S]*?)</script>').allMatches(indexHtml).toList();
    final data = jsonDecode(blocks.single.group(1)!) as Map<String, dynamic>;
    final graph = (data['@graph'] as List).cast<Map<String, dynamic>>();
    final org = graph.singleWhere((n) => n['@type'] == 'ProfessionalService');
    final site = graph.singleWhere((n) => n['@type'] == 'WebSite');

    test('one JSON-LD block, schema.org context', () {
      expect(data['@context'], 'https://schema.org');
    });

    test('the business details match the site configuration', () {
      expect(org['name'], SiteConfig.brandName);
      expect(org['slogan'], SiteConfig.tagline);
      expect(org['url'], '${SiteConfig.website}/');
      expect(org['email'], ContactConfig.email);
      expect(org['telephone'], ContactConfig.phones.first);
      expect(org['contactPoint']['email'], ContactConfig.email);
      expect(org['contactPoint']['telephone'], ContactConfig.phones.first);
      final address = org['address'] as Map<String, dynamic>;
      expect(address['@type'], 'PostalAddress');
      for (final part in [address['streetAddress'], address['addressLocality'], address['addressRegion'], address['postalCode']]) {
        // "Moshi, Pune" in the config is "Moshi" + locality "Pune" here.
        for (final word in (part as String).split(RegExp(r',\s*'))) {
          expect(ContactConfig.address, contains(word), reason: word);
        }
      }
      expect(address['addressCountry'], 'IN');
    });

    test('sameAs lists exactly the configured social profiles', () {
      expect(org['sameAs'], [for (final l in SocialConfig.links) l.url]);
      expect(org['sameAs'], [
        'https://www.instagram.com/yodynix/',
        'https://www.facebook.com/people/Yodynix/61592544453906/',
        'https://www.linkedin.com/company/yodynix/',
      ]);
    });

    test('the logo is the original blue and orange YODYNIX mark, at a stable URL Google accepts', () async {
      final logo = org['logo'] as Map<String, dynamic>;
      expect(logo['url'], '$siteOrigin/logo.png');
      // The site shows the original mark, never a recoloured variant.
      expect(AssetPaths.logo, 'assets/images/brand/yodynix_logo.png');
      final bytes = File('web/logo.png').readAsBytesSync();
      final shown = File(AssetPaths.logo).readAsBytesSync();
      for (final variant in ['yodynix_logo_charcoal.png', 'yodynix_logo_gold.png']) {
        final file = File('assets/images/brand/$variant');
        if (file.existsSync()) expect(shown, isNot(file.readAsBytesSync()), reason: variant);
      }
      // web/logo.png is the same mark at full resolution: same proportions,
      // and both in the brand's blue and orange.
      final (w, h) = pngSize(bytes);
      final (sw, sh) = pngSize(shown);
      expect(w / h, closeTo(sw / sh, 0.01));
      for (final (name, png) in [('web/logo.png', bytes), (AssetPaths.logo, shown)]) {
        final (blue, orange) = await brandColourShares(png);
        expect(blue, greaterThan(0.2), reason: '$name: blue share');
        expect(orange, greaterThan(0.2), reason: '$name: orange share');
      }
      expect((logo['width'], logo['height']), (w, h));
      // Google: at least 112 x 112 px, in a supported format.
      expect(w >= 112 && h >= 112, isTrue);
      expect(String.fromCharCodes(bytes.sublist(1, 4)), 'PNG');
    });

    test('the loading screen shows the same logo file as the header', () {
      final splash = RegExp(r'<div id="splash"[^>]*>\s*(?:<!--[\s\S]*?-->\s*)?<img src="([^"]+)"').firstMatch(indexHtml);
      expect(splash, isNotNull);
      expect(splash!.group(1), 'assets/${AssetPaths.logo}');
      // App icons carry a version, so long-cached copies of the retired gold
      // icons are never reused.
      for (final m in RegExp(r'icons/Icon[^"]*\.png[^"]*').allMatches(indexHtml + File('web/manifest.json').readAsStringSync())) {
        expect(m.group(0), endsWith('?v=2'), reason: m.group(0));
      }
    });

    test('the website is published by the organization', () {
      expect(site['url'], '$siteOrigin/');
      expect(site['name'], SiteConfig.brandName);
      expect(site['publisher'], {'@id': org['@id']});
    });
  });

  group('sharing metadata', () {
    test('Open Graph and Twitter use the official tagline and the 1200 x 630 sharing image', () {
      const title = 'YODYNIX | Technology. Intelligence. Innovation.';
      expect(SiteConfig.tagline, 'Technology. Intelligence. Innovation.');
      expect(HomePage.documentTitle, title, reason: 'the title the app sets, which Google renders');
      expect(indexHtml, contains('<title>$title</title>'));
      expect(meta('property', 'og:title'), title);
      expect(meta('name', 'twitter:title'), title);

      const image = '$siteOrigin/og-image.png';
      expect(meta('property', 'og:url'), '$siteOrigin/');
      expect(meta('property', 'og:site_name'), SiteConfig.brandName);
      expect(meta('property', 'og:image'), image);
      expect(meta('property', 'og:image:width'), '1200');
      expect(meta('property', 'og:image:height'), '630');
      expect(meta('property', 'og:image:alt'), isNotEmpty);
      expect(meta('name', 'twitter:card'), 'summary_large_image');
      expect(meta('name', 'twitter:image'), image);
      expect(pngSize(File('web/og-image.png').readAsBytesSync()), (1200, 630));
    });

    test('the canonical URL is the homepage', () {
      expect(indexHtml, contains('<link rel="canonical" href="$siteOrigin/">'));
    });
  });

  test('the no-JavaScript summary lists every service, opening and social profile', () {
    final noscript = RegExp(r'<noscript>([\s\S]*?)</noscript>').firstMatch(indexHtml)!.group(1)!.replaceAll('&amp;', '&');
    for (final s in ServicesContent.services) {
      expect(noscript, contains(s.title), reason: s.title);
    }
    for (final o in CareersContent.allOpenings) {
      expect(noscript, contains(o.title), reason: o.title);
    }
    expect(noscript, isNot(contains('Junior Flutter Developer')));
    for (final l in SocialConfig.links) {
      expect(noscript, contains('href="${l.url}"'), reason: l.platform.label);
    }
    expect(noscript, contains(ContactConfig.phones.first));
  });

  testWidgets('the footer and the Contact section open all three social profiles', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(1400, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch') opened.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    // The real homepage, which holds both the Contact section and the footer.
    await tester.runAsync(AssetRegistry.instance.init);
    await tester.pumpWidget(const YodynixApp());
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(seconds: 1));

    final urls = [for (final l in SocialConfig.links) l.url];

    // Footer: one round icon button per profile, named by its tooltip.
    for (final label in ['Instagram', 'Facebook', 'LinkedIn']) {
      await tester.ensureVisible(find.byTooltip(label));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byTooltip(label));
      await tester.pump();
    }
    expect(opened, urls);

    // Each button shows its platform's official mark, never a generic icon
    // (camera, briefcase, Material "f").
    for (final link in SocialConfig.links) {
      final button = find.byTooltip(link.platform.label);
      expect(
        find.descendant(of: button, matching: find.byWidgetPredicate((w) => w is BrandSocialIcon && w.platform == link.platform)),
        findsOneWidget,
        reason: link.platform.label,
      );
      expect(find.descendant(of: button, matching: find.byType(Icon)), findsNothing, reason: link.platform.label);
      final painter = tester.widget<CustomPaint>(
        find.descendant(of: button, matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BrandGlyphPainter)),
      );
      expect((painter.painter! as BrandGlyphPainter).platform, link.platform);
    }

    // Contact: one "Connect With Us" card with a tile per profile.
    opened.clear();
    await tester.ensureVisible(find.text('Connect With Us'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Connect With Us'), findsOneWidget);
    for (final line in ['Instagram', 'Facebook', 'LinkedIn']) {
      await tester.tap(find.text(line));
      await tester.pump();
    }
    expect(opened, urls);
    // Each profile line carries its platform's mark.
    final card = find.ancestor(of: find.text('Connect With Us'), matching: find.byType(HoverCard)).first;
    for (final link in SocialConfig.links) {
      expect(
        find.descendant(of: card, matching: find.byWidgetPredicate((w) => w is BrandSocialIcon && w.platform == link.platform)),
        findsOneWidget,
        reason: link.platform.label,
      );
    }
    expect(tester.takeException(), isNull);
  });
}
