import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/app/yodynix_app.dart';
import 'package:yodynix_website/features/contact/contact_wizard.dart';
import 'package:yodynix_website/features/expertise/expertise_page.dart';
import 'package:yodynix_website/features/expertise/expertise_section.dart';
import 'package:yodynix_website/features/home/hero_stats_bar.dart';
import 'package:yodynix_website/features/services/services_page.dart';
import 'package:yodynix_website/features/services/services_section.dart';
import 'package:yodynix_website/shared/layouts/site_navbar.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const YodynixApp());
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (label, size) in const [('desktop', Size(1440, 900)), ('tablet', Size(820, 1180)), ('mobile', Size(390, 844))]) {
    testWidgets('homepage renders without layout errors on $label', (tester) async {
      await pumpAt(tester, size);
      expect(find.byType(HeroStatsBar), findsOneWidget);
      expect(find.byType(ContactWizard), findsOneWidget);
      // About, Services, Expertise and Internship live on their own pages.
      expect(find.byType(ServicesSection), findsNothing);
      expect(find.byType(ExpertiseSection), findsNothing);
      expect(find.text('Meet Our Team'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Expertise and View all services open their own pages', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    final navbar = find.byType(SiteNavbar);
    await tester.tap(find.descendant(of: navbar, matching: find.text('Expertise')));
    await settle();
    expect(find.byType(ExpertisePage), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(SiteNavbar).last, matching: find.text('Services')).last);
    await settle();
    await tester.tap(find.text('View all services'));
    await settle();
    expect(find.byType(ServicesPage), findsOneWidget);
    expect(find.byType(ExpertisePage), findsNothing, reason: 'the Services page opens on top of the Expertise page');
    expect(tester.takeException(), isNull);
  });

  testWidgets('enquiry wizard starts on step 1 with Continue disabled until a service is chosen', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    final cont = find.text('Continue');
    await tester.ensureVisible(cont);
    expect(find.text('STEP 1 OF 2'), findsOneWidget);
    await tester.tap(cont);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('STEP 1 OF 2'), findsOneWidget, reason: 'Continue is disabled with nothing selected');
    final card = find.descendant(of: find.byType(ContactWizard), matching: find.text('Website Development'));
    await tester.ensureVisible(card);
    await tester.pump();
    await tester.tap(card);
    await tester.pump();
    await tester.ensureVisible(cont);
    await tester.pump();
    await tester.tap(cont);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('STEP 2 OF 2'), findsOneWidget);
  });

  testWidgets('Get Started scrolls to the contact form', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    await tester.tap(find.text('Get Started'));
    // Decorative visuals animate continuously, so pump for the scroll duration
    // instead of waiting for the tree to settle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final top = tester.getTopLeft(find.byType(ContactWizard)).dy;
    expect(top, lessThan(900));
  });

  testWidgets('client login opens the coming-soon dialog', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    await tester.tap(find.text('Client Login').first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Client Portal: Coming Soon'), findsOneWidget);
  });
}
