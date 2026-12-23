import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/app/yodynix_app.dart';
import 'package:yodynix_website/features/home/hero_showcase.dart';
import 'package:yodynix_website/features/portfolio/portfolio_page.dart';
import 'package:yodynix_website/features/contact/contact_wizard.dart';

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
    testWidgets('hero shows the headline, three project previews and both CTAs on $label', (tester) async {
      await pumpAt(tester, size);
      expect(find.byType(HeroShowcase), findsOneWidget);
      for (final p in heroShowcaseProjects) {
        expect(find.text(p.name), findsOneWidget, reason: p.name);
      }
      expect(find.byType(Image), findsAtLeastNWidgets(3));
      expect(find.text('Explore Our Work'), findsOneWidget);
      expect(find.text('Start a Project'), findsOneWidget);
      expect(find.text('Website Development'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Explore Our Work opens the Portfolio', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    await tester.tap(find.text('Explore Our Work'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PortfolioPage), findsOneWidget);
  });

  testWidgets('Start a Project scrolls to the contact form', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    await tester.tap(find.text('Start a Project'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(ContactWizard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
