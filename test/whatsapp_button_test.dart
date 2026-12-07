import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yodynix_website/core/constants/site_config.dart';
import 'package:yodynix_website/shared/widgets/whatsapp_button.dart';

Widget _app(Size size) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(
    builder: (context, child) => WhatsAppOverlay(child: child!),
    home: const Scaffold(body: Center(child: Text('page'))),
  ),
);

void main() {
  test('opens the official number with the agreed message', () {
    expect(ContactConfig.floatingWhatsappNumber, '919766182320');
    expect(
      ContactConfig.floatingWhatsappMessage,
      'Hello YODYNIX Team, I visited your website and would like to know more about your services.',
    );
  });

  for (final (name, size, label) in [
    ('desktop', const Size(1440, 900), true),
    ('tablet', const Size(800, 1000), true),
    ('mobile', const Size(390, 844), false),
  ]) {
    testWidgets('$name: button sits bottom-right, label $label', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(size));
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('page'), findsOneWidget);
      expect(find.text('Chat with us'), label ? findsOneWidget : findsNothing);
      final box = tester.getRect(find.byType(WhatsAppButton));
      expect(box.right, greaterThan(size.width - 40));
      expect(box.bottom, greaterThan(size.height - 40));
      expect(box.right, lessThanOrEqualTo(size.width));
      expect(box.bottom, lessThanOrEqualTo(size.height));
      if (!label) expect(box.width, lessThan(60));
      expect(find.bySemanticsLabel('Chat with YODYNIX on WhatsApp'), findsOneWidget);
      semantics.dispose();
    });
  }
}
