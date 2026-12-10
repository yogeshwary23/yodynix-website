import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yodynix_website/features/contact/contact_wizard.dart';
import 'package:yodynix_website/models/contact_enquiry.dart';
import 'package:yodynix_website/providers/section_navigator.dart';
import 'package:yodynix_website/repositories/contact_repository.dart';

class _FakeRepository implements ContactRepository {
  final sent = <ContactEnquiry>[];
  Completer<SubmissionResult>? pending;

  @override
  Future<SubmissionResult> submit(ContactEnquiry enquiry) {
    sent.add(enquiry);
    return (pending = Completer<SubmissionResult>()).future;
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late _FakeRepository repo;
  late SectionNavigator navigator;

  Future<void> pump(WidgetTester tester, [Size size = const Size(1200, 1600)]) async {
    repo = _FakeRepository();
    navigator = SectionNavigator();
    addTearDown(navigator.dispose);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SectionNavigatorScope(
          navigator: navigator,
          child: Scaffold(body: SingleChildScrollView(child: ContactWizard(repository: repo))),
        ),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pump();
  }

  // The step animation starts on the frame after setState, so two pumps.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text);
    await tester.ensureVisible(f);
    await tester.tap(f);
    await settle(tester);
  }

  bool enabled(WidgetTester tester, String label) {
    final button = find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;
    return tester.widget<InkWell>(button).onTap != null;
  }

  Future<void> fill(WidgetTester tester, String label, String value) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), value);
    await tester.pump();
  }

  Future<void> reachDetails(WidgetTester tester) async {
    await tapText(tester, 'Website Development');
    await tapText(tester, 'E-commerce Development');
    await tapText(tester, 'Continue');
  }

  Future<void> fillDetails(WidgetTester tester) async {
    await fill(tester, 'Full Name *', 'Asha Patil');
    await fill(tester, 'WhatsApp / Mobile Number *', '+91 98765 43210');
    await fill(tester, 'Description *', 'We need a five-page website for our shop.');
  }

  testWidgets('has exactly two steps and none of the removed fields', (tester) async {
    await pump(tester);
    expect(find.text('STEP 1 OF 2'), findsOneWidget);
    expect(find.text('Select Your Service'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await reachDetails(tester);
    expect(find.text('STEP 2 OF 2'), findsOneWidget);
    expect(find.text('Your Details'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    for (final gone in ['Email', 'Company', 'Budget', 'Timeline', 'Website URL', 'Project Title', 'Additional Requirements', 'Review']) {
      expect(find.textContaining(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('step 1: exactly the six services, multi-select, Continue disabled until one is chosen', (tester) async {
    await pump(tester);
    for (final s in [
      'Website Development',
      'Mobile Application Development',
      'Custom Software / ERP',
      'E-commerce Development',
      'AI Solutions & Chatbots',
      'Other',
    ]) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    for (final removed in ['Digital Marketing', 'UI/UX Design', 'Branding & Digital Presence', 'Business Automation']) {
      expect(find.text(removed), findsNothing, reason: removed);
    }
    expect(enabled(tester, 'Continue'), isFalse);
    await tapText(tester, 'Website Development');
    await tapText(tester, 'AI Solutions & Chatbots');
    expect(enabled(tester, 'Continue'), isTrue);
    await tapText(tester, 'Website Development');
    await tapText(tester, 'AI Solutions & Chatbots');
    expect(enabled(tester, 'Continue'), isFalse);
  });

  testWidgets('step 2: name, WhatsApp number and description are all required', (tester) async {
    await pump(tester);
    await reachDetails(tester);
    expect(enabled(tester, 'Submit Inquiry'), isFalse);
    await fill(tester, 'Full Name *', 'A');
    await fill(tester, 'WhatsApp / Mobile Number *', '12');
    await fill(tester, 'Description *', 'short');
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please add a little more detail (at least 10 characters)'), findsOneWidget);
    expect(find.text('Please enter a valid Indian mobile number'), findsOneWidget);
    expect(enabled(tester, 'Submit Inquiry'), isFalse);
    await fill(tester, 'Full Name *', 'Asha Patil');
    await fill(tester, 'WhatsApp / Mobile Number *', '+91 98765 43210');
    expect(enabled(tester, 'Submit Inquiry'), isFalse, reason: 'description still too short');
    for (final bad in ['5876543210', '987654321', '+1 415 555 2671']) {
      await fill(tester, 'WhatsApp / Mobile Number *', bad);
      await fill(tester, 'Description *', 'We need a five-page website.');
      expect(enabled(tester, 'Submit Inquiry'), isFalse, reason: bad);
    }
    for (final good in ['9876543210', '+91 98765 43210', '098765 43210']) {
      await fill(tester, 'WhatsApp / Mobile Number *', good);
      await fill(tester, 'Description *', 'We need a five-page website.');
      expect(enabled(tester, 'Submit Inquiry'), isTrue, reason: good);
    }
    await fill(tester, 'WhatsApp / Mobile Number *', '+91 98765 43210');
    await fill(tester, 'Description *', 'We need a five-page website.');
    expect(enabled(tester, 'Submit Inquiry'), isTrue);
  });

  testWidgets('Back keeps the selected services and the typed details', (tester) async {
    await pump(tester);
    await reachDetails(tester);
    await fillDetails(tester);
    await tapText(tester, 'Back');
    expect(find.text('STEP 1 OF 2'), findsOneWidget);
    await tapText(tester, 'Continue');
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Full Name *')).controller!.text, 'Asha Patil');
    expect(enabled(tester, 'Submit Inquiry'), isTrue);
  });

  testWidgets('submits once, shows success only after the backend confirms', (tester) async {
    await pump(tester);
    await reachDetails(tester);
    await fillDetails(tester);
    final submit = find.text('Submit Inquiry');
    await tester.ensureVisible(submit);
    final at = tester.getCenter(submit);
    await tester.tapAt(at);
    await tester.pump();
    // A second tap while the request is in flight sends nothing more.
    await tester.tapAt(at);
    await tester.pump();
    expect(repo.sent, hasLength(1));
    expect(find.text('Thank you!'), findsNothing);

    final e = repo.sent.single;
    expect(e.services, ['Website Development', 'E-commerce Development']);
    expect(e.fullName, 'Asha Patil');
    expect(e.description, 'We need a five-page website for our shop.');
    expect(e.mobile, '+91 98765 43210');
    expect(e.submissionId, hasLength(32));
    expect(e.toMap().keys.toSet(), {'fullName', 'mobile', 'services', 'description', 'submissionId', 'elapsedMs'});

    repo.pending!.complete(const SubmissionResult(SubmissionStatus.success));
    await settle(tester);
    expect(find.text('Thank you!'), findsOneWidget);
    expect(find.text('Your inquiry has been received. Our team will contact you shortly on WhatsApp.'), findsOneWidget);
    expect(find.text('Back to Homepage'), findsOneWidget);
    expect(repo.sent, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed submission keeps the answers; the retry reuses the same submission id', (tester) async {
    await pump(tester);
    await reachDetails(tester);
    await fillDetails(tester);
    await tapText(tester, 'Submit Inquiry');
    repo.pending!.complete(const SubmissionResult(SubmissionStatus.failure));
    await settle(tester);
    expect(find.textContaining('could not send your inquiry'), findsOneWidget);
    expect(find.text('Thank you!'), findsNothing);
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Full Name *')).controller!.text, 'Asha Patil');

    await tapText(tester, 'Submit Inquiry');
    expect(repo.sent, hasLength(2));
    expect(repo.sent[1].submissionId, repo.sent[0].submissionId);
    repo.pending!.complete(const SubmissionResult(SubmissionStatus.success));
    await settle(tester);
    expect(find.text('Thank you!'), findsOneWidget);
  });

  testWidgets('"backend not connected" is never reported as success', (tester) async {
    await pump(tester);
    await reachDetails(tester);
    await fillDetails(tester);
    await tapText(tester, 'Submit Inquiry');
    repo.pending!.complete(const SubmissionResult(SubmissionStatus.backendNotConnected));
    await settle(tester);
    expect(find.text('Thank you!'), findsNothing);
    expect(find.textContaining('not connected'), findsOneWidget);
  });

  testWidgets('a CTA prefill selects the matching service card', (tester) async {
    await pump(tester);
    navigator.contactPrefill.value = 'Mobile App Development';
    await settle(tester);
    navigator.contactPrefill.value = 'Digital Marketing'; // no longer offered: lands on Other
    await settle(tester);
    await tapText(tester, 'Continue');
    await fill(tester, 'Full Name *', 'Asha Patil');
    await fill(tester, 'WhatsApp / Mobile Number *', '9876543210');
    await fill(tester, 'Description *', 'Need a mobile app for deliveries.');
    await tapText(tester, 'Submit Inquiry');
    expect(repo.sent.single.services, ['Mobile Application Development', 'Other']);
  });

  for (final size in const [Size(390, 844), Size(820, 1180)]) {
    testWidgets('renders both steps without overflow at ${size.width.toInt()}px', (tester) async {
      await pump(tester, size);
      await reachDetails(tester);
      await fillDetails(tester);
      expect(find.text('Submit Inquiry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
