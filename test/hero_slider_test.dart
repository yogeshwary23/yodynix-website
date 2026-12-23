import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/app/yodynix_app.dart';
import 'package:yodynix_website/features/home/hero_slider.dart';
import 'package:yodynix_website/features/home/hero_slides.dart';
import 'package:yodynix_website/features/home/hero_stats_bar.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpAt(WidgetTester tester, Size size, {bool reduceMotion = false}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const YodynixApp());
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> afterSixSeconds(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 100));
  }

  test('there is a slide for each headline service, each with its own copy and image', () {
    expect(heroSlides, hasLength(6));
    expect({for (final s in heroSlides) s.headlineLead}, hasLength(6));
    expect({for (final s in heroSlides) s.imageName}, hasLength(6));
  });

  for (final (label, size) in const [
    ('desktop', Size(1440, 900)),
    ('laptop', Size(1366, 768)),
    ('tablet', Size(820, 1180)),
    ('mobile', Size(390, 844)),
  ]) {
    testWidgets('hero shows a headline and no buttons or slider controls on $label', (tester) async {
      await pumpAt(tester, size);
      final hero = find.byType(HeroSlider);
      expect(hero, findsOneWidget);
      expect(find.textContaining('Technology That Moves Your Business'), findsOneWidget);
      for (final label in ['Explore Our Work', 'Start a Project', 'Explore E-commerce']) {
        expect(find.descendant(of: hero, matching: find.text(label)), findsNothing, reason: label);
      }
      expect(find.descendant(of: hero, matching: find.textContaining(' / 06')), findsNothing);
      expect(find.bySemanticsLabel('Next slide'), findsNothing);
      expect(find.bySemanticsLabel('Previous slide'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Go to slide')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('on a 1366x768 laptop the whole Our Impact card is on the first screen', (tester) async {
    await pumpAt(tester, const Size(1366, 768));
    await tester.pump(const Duration(seconds: 1)); // the card has finished easing into place
    final card = tester.getRect(find.byType(HeroStatsBar));
    final hero = tester.getRect(find.byType(HeroSlider));
    expect(card.top, greaterThanOrEqualTo(hero.bottom), reason: 'the card sits below the hero, not over it');
    expect(card.top - hero.bottom, inInclusiveRange(16, 40), reason: 'with a small, even gap');
    // The floating WhatsApp button (28 from the edge, 56 high) must not cover a figure.
    expect(card.bottom, lessThanOrEqualTo(768 - 28 - 56), reason: 'card bottom ${card.bottom}');
  });

  testWidgets('on a phone the hero and the card do not overlap and nothing overflows sideways', (tester) async {
    await pumpAt(tester, const Size(390, 844));
    final card = tester.getRect(find.byType(HeroStatsBar));
    final hero = tester.getRect(find.byType(HeroSlider));
    expect(card.top, greaterThanOrEqualTo(hero.bottom));
    expect(card.left, greaterThanOrEqualTo(0));
    expect(card.right, lessThanOrEqualTo(390));
    expect(tester.takeException(), isNull);
  });

  testWidgets('slides change by themselves, in order, and wrap around', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.textContaining('Technology That Moves Your Business'), findsOneWidget);
    for (final slide in heroSlides.skip(1)) {
      await afterSixSeconds(tester);
      expect(find.textContaining(slide.headlineLead), findsOneWidget, reason: slide.eyebrow);
    }
    await afterSixSeconds(tester);
    expect(find.textContaining('Technology That Moves Your Business'), findsOneWidget, reason: 'wraps to the first slide');
    expect(tester.takeException(), isNull);
  });

  testWidgets('hovering pauses the slider and leaving resumes it', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 300));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(const Offset(720, 320));
    await tester.pump();
    await tester.pump(const Duration(seconds: 14));
    expect(find.textContaining('Technology That Moves Your Business'), findsOneWidget);
    await mouse.moveTo(const Offset(5, 100));
    await tester.pump(); // the mouse tracker reports the exit after a frame
    await afterSixSeconds(tester);
    expect(find.textContaining('Websites That Make a'), findsOneWidget);
  });

  testWidgets('with reduced motion the slider does not advance by itself', (tester) async {
    await pumpAt(tester, const Size(1440, 900), reduceMotion: true);
    await tester.pump(const Duration(seconds: 20));
    expect(find.textContaining('Technology That Moves Your Business'), findsOneWidget);
  });

  testWidgets('swiping changes slide on touch screens', (tester) async {
    await pumpAt(tester, const Size(390, 844));
    await tester.fling(find.byType(HeroSlider), const Offset(-300, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Websites That Make a'), findsOneWidget);
  });
}
