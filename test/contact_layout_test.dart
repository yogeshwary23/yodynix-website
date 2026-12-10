import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/core/constants/site_config.dart';
import 'package:yodynix_website/features/contact/contact_section.dart';
import 'package:yodynix_website/providers/section_navigator.dart';
import 'package:yodynix_website/repositories/contact_repository.dart';
import 'package:yodynix_website/shared/widgets/cards.dart';
import 'package:yodynix_website/shared/widgets/social_icon.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late List<String> opened;

  Future<(Rect, Rect)> pumpAt(WidgetTester tester, Size size) async {
    opened = [];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launch') opened.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    final navigator = SectionNavigator();
    addTearDown(navigator.dispose);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SectionNavigatorScope(
          navigator: navigator,
          child: const Scaffold(
            body: SingleChildScrollView(child: ContactSection(repository: PendingBackendContactRepository())),
          ),
        ),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump(const Duration(seconds: 1));
    Rect cardOf(String label) {
      final card = find.ancestor(of: find.text(label, skipOffstage: false), matching: find.byType(HoverCard, skipOffstage: false));
      expect(card, findsOneWidget, reason: label);
      return tester.getRect(card);
    }

    return (cardOf('Connect With Us'), cardOf('Office Address'));
  }

  for (final (name, size) in const [('desktop', Size(1440, 900)), ('tablet', Size(820, 1180))]) {
    testWidgets('Connect With Us and Office Address are equal cards in one row on $name', (tester) async {
      final (social, address) = await pumpAt(tester, size);
      expect(social.top, closeTo(address.top, 0.5), reason: 'same row');
      expect(social.width, closeTo(address.width, 0.5), reason: 'exactly equal width');
      expect(social.height, closeTo(address.height, 0.5), reason: 'equal height');
      expect(social.right, lessThan(address.left), reason: 'social on the left, address on the right');

      // Same badge-then-text rhythm in both cards.
      final addressCard = find.ancestor(of: find.text('Office Address'), matching: find.byType(HoverCard));
      final socialCard = find.ancestor(of: find.text('Connect With Us'), matching: find.byType(HoverCard));
      final addressBadge = tester.getRect(find.descendant(of: addressCard, matching: find.byType(IconBadge)));
      final socialBadge = tester.getRect(find.descendant(of: socialCard, matching: find.byType(IconBadge)));
      expect(socialBadge.top, closeTo(addressBadge.top, 0.5));
      expect(socialBadge.size, addressBadge.size);
      expect(tester.getRect(find.text('Connect With Us')).top, closeTo(tester.getRect(find.text('Office Address')).top, 0.5));

      // Instagram, Facebook and LinkedIn share one horizontal row inside the card.
      final tiles = [for (final n in ['Instagram', 'Facebook', 'LinkedIn']) tester.getRect(find.text(n))];
      expect(tiles[0].center.dy, closeTo(tiles[1].center.dy, 0.5));
      expect(tiles[1].center.dy, closeTo(tiles[2].center.dy, 0.5));
      expect(tiles[0].right, lessThan(tiles[1].left));
      expect(tiles[1].right, lessThan(tiles[2].left));
      for (final t in tiles) {
        expect(social.contains(t.topLeft) && social.contains(t.bottomRight), isTrue, reason: 'names stay inside the card');
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the cards stack on a phone', (tester) async {
    final (social, address) = await pumpAt(tester, const Size(390, 844));
    expect(social.left, closeTo(address.left, 0.5));
    expect(social.width, closeTo(address.width, 0.5));
    expect(address.top, greaterThan(social.bottom - 0.5), reason: 'address below social');
    // The three profiles still fit in one row.
    final tops = [for (final n in ['Instagram', 'Facebook', 'LinkedIn']) tester.getRect(find.text(n)).center.dy];
    expect(tops[0], closeTo(tops[1], 0.5));
    expect(tops[1], closeTo(tops[2], 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each profile shows its own mark and name and opens its own URL', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    final card = find.ancestor(of: find.text('Connect With Us'), matching: find.byType(HoverCard));
    for (final link in SocialConfig.links) {
      expect(
        find.descendant(of: card, matching: find.byWidgetPredicate((w) => w is BrandSocialIcon && w.platform == link.platform)),
        findsOneWidget,
        reason: link.platform.label,
      );
      await tester.tap(find.text(link.platform.label));
      await tester.pump();
    }
    expect(opened, [for (final l in SocialConfig.links) l.url]);
  });

  testWidgets('Get Directions opens the unchanged Google Maps link', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    await tester.tap(find.text('Get Directions'));
    await tester.pump();
    expect(opened, [ContactConfig.directionsUrl]);
  });

  testWidgets('hovering a profile lifts it', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    final before = tester.getRect(find.text('Instagram')).top;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(find.text('Instagram')));
    await mouse.moveTo(tester.getCenter(find.text('Instagram')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getRect(find.text('Instagram')).top, lessThan(before));
  });

  testWidgets('address, email and phone are unchanged', (tester) async {
    await pumpAt(tester, const Size(1440, 900));
    expect(find.text(ContactConfig.address), findsOneWidget);
    expect(find.text(ContactConfig.email), findsOneWidget);
    expect(find.text(ContactConfig.phones.first), findsOneWidget);
  });
}
