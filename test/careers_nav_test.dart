import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/app/yodynix_app.dart';
import 'package:yodynix_website/features/careers/careers_page.dart';
import 'package:yodynix_website/models/about_page.dart';
import 'package:yodynix_website/services/asset_registry.dart';
import 'package:yodynix_website/shared/layouts/site_navbar.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(AssetRegistry.instance.init);
    await tester.pumpWidget(const YodynixApp());
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  bool onCareers(WidgetTester tester) => find.byType(CareersPage, skipOffstage: false).evaluate().isNotEmpty;

  final navCareers = find.descendant(of: find.byType(SiteNavbar), matching: find.text('Careers'));

  testWidgets('desktop: Careers is its own item between Expertise and Contact, not under About', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    final x = [for (final l in ['Expertise', 'Careers', 'Contact']) tester.getCenter(find.descendant(of: find.byType(SiteNavbar), matching: find.text(l)).first).dx];
    expect(x[0], lessThan(x[1]));
    expect(x[1], lessThan(x[2]));

    await tester.tap(find.descendant(of: find.byType(SiteNavbar), matching: find.text('About')));
    await settle(tester);
    expect(navCareers, findsOneWidget); // only the bar item

    await tester.tap(navCareers);
    await settle(tester);
    expect(onCareers(tester), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile drawer: Careers is a top-level entry and About lists only its pages', (tester) async {
    await pumpAt(tester, const Size(390, 844));
    await tester.tap(find.byTooltip('Open menu'));
    await settle(tester);
    final drawer = find.byType(Drawer);
    expect(find.descendant(of: drawer, matching: find.text('Careers')), findsOneWidget);

    await tester.tap(find.descendant(of: drawer, matching: find.text('About')));
    await settle(tester);
    for (final p in AboutPage.values) {
      expect(find.descendant(of: drawer, matching: find.text(p.title)), findsOneWidget);
    }
    expect(find.descendant(of: drawer, matching: find.text('Careers')), findsOneWidget);

    await tester.tap(find.descendant(of: drawer, matching: find.text('Careers')));
    await settle(tester);
    expect(onCareers(tester), isTrue);
    expect(tester.takeException(), isNull);
  });
}
