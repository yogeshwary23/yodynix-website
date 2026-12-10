import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/analytics/analytics.dart';
import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/contact_enquiry.dart';
import '../../models/site_section.dart';
import '../../providers/section_navigator.dart';
import '../../repositories/contact_repository.dart';
import '../../repositories/content/services_content.dart';
import '../../services/link_service.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/widgets/buttons.dart';

/// What a visitor can ask for in step 1, with the icon shown on its card.
const _serviceCards = <(String, IconData)>[
  ('Website Development', Icons.language_rounded),
  ('Mobile Application Development', Icons.smartphone_rounded),
  ('Custom Software / ERP', Icons.settings_suggest_outlined),
  ('E-commerce Development', Icons.shopping_bag_outlined),
  ('AI Solutions & Chatbots', Icons.smart_toy_outlined),
  ('Other', Icons.more_horiz_rounded),
];

const _stepCount = 2;

/// Service names used elsewhere on the site (service pages, "Request Demo")
/// and the card each one selects here.
const _prefillAliases = <String, String>{
  'Mobile App Development': 'Mobile Application Development',
  'Custom Software Development': 'Custom Software / ERP',
  'ERP & Business Management Solutions': 'Custom Software / ERP',
  'AI Solutions & Automation': 'AI Solutions & Chatbots',
  ServicesContent.websiteDemoRequest: 'Website Development',
  ServicesContent.careersEnquiry: 'Other',
  // Services the form no longer lists land on "Other".
  'Digital Marketing': 'Other',
  'UI/UX Design': 'Other',
  'Branding & Digital Presence': 'Other',
  'Business Automation': 'Other',
};

/// Two-step enquiry: pick one or more services, then leave a name and a
/// WhatsApp number. Success is shown only after the backend confirms the
/// enquiry was saved; a failure keeps everything entered.
class ContactWizard extends StatefulWidget {
  const ContactWizard({super.key, required this.repository});

  final ContactRepository repository;

  @override
  State<ContactWizard> createState() => _ContactWizardState();
}

class _ContactWizardState extends State<ContactWizard> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _mobile = TextEditingController();

  final List<String> _services = [];

  int _step = 0;
  bool _forward = true;
  bool _submitting = false;
  bool _sent = false;
  String? _error;
  DateTime _shownAt = DateTime.now();
  String _submissionId = _newSubmissionId();
  ValueNotifier<String?>? _prefill;

  static final _indianMobile = RegExp(r'^(?:\+?91|0)?[6-9]\d{9}$');

  static String _newSubmissionId() {
    final random = Random.secure();
    return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  List<TextEditingController> get _controllers => [_name, _mobile, _description];

  @override
  void initState() {
    super.initState();
    for (final c in _controllers) {
      c.addListener(_refresh);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prefill = SectionNavigatorScope.read(context).contactPrefill;
    if (prefill != _prefill) {
      _prefill?.removeListener(_applyPrefill);
      _prefill = prefill..addListener(_applyPrefill);
      _readPrefill();
    }
  }

  @override
  void dispose() {
    _prefill?.removeListener(_applyPrefill);
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // ── Prefill from CTAs ("Request Demo", service pages, …) ────────────────

  bool _readPrefill() {
    final raw = _prefill?.value;
    if (raw == null) return false;
    final card = _prefillAliases[raw] ?? raw;
    if (!_serviceCards.any((c) => c.$1 == card)) return false;
    if (_sent) _resetAll();
    if (!_services.contains(card)) _services.add(card);
    return true;
  }

  void _applyPrefill() {
    if (_readPrefill()) {
      setState(() {
        _forward = false;
        _step = 0;
      });
    }
  }

  // ── Validation ──────────────────────────────────────────────────────────

  String? _nameError(String? v) => (v == null || v.trim().length < 2) ? 'Please enter your full name' : null;

  String? _mobileError(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Please enter your WhatsApp / mobile number';
    // Ten digits starting 6-9, optionally behind +91, 91 or 0 (same rule as the Worker).
    if (!_indianMobile.hasMatch(t.replaceAll(RegExp(r'[\s\-()]'), ''))) return 'Please enter a valid Indian mobile number';
    return null;
  }

  String? _descriptionError(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Please tell us briefly what you are looking for';
    if (t.length < 10) return 'Please add a little more detail (at least 10 characters)';
    return null;
  }

  bool get _servicesValid => _services.isNotEmpty;
  bool get _detailsValid =>
      _nameError(_name.text) == null && _mobileError(_mobile.text) == null && _descriptionError(_description.text) == null;

  // ── Navigation ──────────────────────────────────────────────────────────

  void _go(int step) {
    setState(() {
      _forward = step > _step;
      _step = step;
      _error = null;
    });
  }

  // ── Submission ──────────────────────────────────────────────────────────

  Future<void> _submit() async {
    // One request at a time, and never again once it has been accepted.
    if (_submitting || _sent || !_servicesValid || !_detailsValid) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final enquiry = ContactEnquiry(
      fullName: _name.text.trim(),
      mobile: _mobile.text.trim(),
      services: List.of(_services),
      description: _description.text.trim(),
      submissionId: _submissionId,
      timeToComplete: DateTime.now().difference(_shownAt),
    );
    final result = await widget.repository.submit(enquiry);
    if (!mounted) return;
    if (result.status == SubmissionStatus.success) {
      trackEvent('generate_lead', {'service': enquiry.services.join(', ')});
      setState(() {
        _submitting = false;
        _sent = true;
      });
      return;
    }
    // Everything the visitor entered is kept so they can simply retry.
    setState(() {
      _submitting = false;
      _error = switch (result.status) {
        SubmissionStatus.backendNotConnected =>
          'Online enquiries are not connected yet, so nothing was sent. Please email ${ContactConfig.email} for now.',
        _ =>
          result.message ??
              'We could not send your inquiry just now. Your answers are still here, so please try again or email ${ContactConfig.email}.',
      };
    });
  }

  void _resetAll() {
    for (final c in _controllers) {
      c.clear();
    }
    _services.clear();
    _step = 0;
    _forward = true;
    _error = null;
    _sent = false;
    _shownAt = DateTime.now();
    _submissionId = _newSubmissionId();
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 380);
    final keyOf = _sent ? 'sent' : 'step-$_step';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_sent) ...[
          _Progress(step: _step, duration: duration),
          SizedBox(height: context.responsive(mobile: 24.0, desktop: 34.0)),
        ],
        AnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous.map((w) => Positioned(top: 0, left: 0, right: 0, child: w)), ?current],
            ),
            transitionBuilder: (child, animation) {
              final entering = child.key == ValueKey(keyOf);
              final dx = (entering ? 1 : -1) * (_forward ? 1 : -1) * 0.05;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(animation), child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(keyOf),
              child: _sent ? _success(context) : (_step == 0 ? _servicesStep(context) : _detailsStep(context)),
            ),
          ),
        ),
        if (!_sent) ...[const SizedBox(height: 28), _footer(context)],
      ],
    );
  }

  Widget _heading(BuildContext context, String title, String subtitle) {
    final size = context.responsive(mobile: 24.0, desktop: 32.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: AppTypography.display(fontSize: size, fontWeight: FontWeight.w700, color: AppColors.cardHeading)),
        ),
        const SizedBox(height: 10),
        Text(subtitle, style: AppTypography.body(fontSize: 15.5, color: AppColors.cardBody, height: 1.55)),
        const SizedBox(height: 26),
      ],
    );
  }

  // Step 1 ------------------------------------------------------------------
  Widget _servicesStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(context, 'Select Your Service', 'Choose everything you are interested in. You can pick more than one.'),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 480 ? 2 : 1;
            const gap = 12.0;
            final width = (c.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (label, icon) in _serviceCards)
                  SizedBox(
                    width: width,
                    child: _ChoiceCard(
                      label: label,
                      icon: icon,
                      selected: _services.contains(label),
                      onTap: () => setState(() => _services.contains(label) ? _services.remove(label) : _services.add(label)),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // Step 2 ------------------------------------------------------------------
  Widget _detailsStep(BuildContext context) {
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading(context, 'Your Details', 'Leave your number and a few words about what you need. All fields are required.'),
          _field(_name, 'Full Name *', Icons.person_outline_rounded, validator: _nameError, autofill: const [AutofillHints.name]),
          const SizedBox(height: 16),
          _field(
            _mobile,
            'WhatsApp / Mobile Number *',
            Icons.phone_iphone_rounded,
            keyboard: TextInputType.phone,
            validator: _mobileError,
            autofill: const [AutofillHints.telephoneNumber],
            formatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d+\-\s()]'))],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            minLines: 4,
            maxLines: 8,
            maxLength: 1500,
            keyboardType: TextInputType.multiline,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(
              labelText: 'Description *',
              hintText: 'Tell us briefly what you need. Our team will contact you on WhatsApp.',
              alignLabelWithHint: true,
            ),
            validator: _descriptionError,
          ),
          if (_error != null) ...[
            const SizedBox(height: 18),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.errorOnCard.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.errorOnCard.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 20, color: AppColors.errorOnCard),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_error!, style: AppTypography.body(fontSize: 14, color: AppColors.errorOnCard, height: 1.5))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Footer ------------------------------------------------------------------
  Widget _footer(BuildContext context) {
    final onDetails = _step == 1;
    final compact = context.screenWidth < 520;
    final back = onDetails
        ? SecondaryButton(label: 'Back', icon: Icons.arrow_back_rounded, onPressed: _submitting ? null : () => _go(0))
        : const SizedBox.shrink();
    final Widget forward = onDetails
        ? PrimaryButton(
            label: 'Submit Inquiry',
            icon: Icons.send_rounded,
            size: ButtonSize.large,
            loading: _submitting,
            onPressed: _detailsValid && _servicesValid ? _submit : null,
          )
        : PrimaryButton(label: 'Continue', size: ButtonSize.large, onPressed: _servicesValid ? () => _go(1) : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact) ...[
          Align(alignment: Alignment.center, child: forward),
          if (onDetails) ...[const SizedBox(height: 10), Align(alignment: Alignment.center, child: back)],
        ] else
          Row(children: [back, const Spacer(), forward]),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.cardMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Your details are used only to respond to your inquiry.',
                style: AppTypography.body(fontSize: 13, color: AppColors.cardMuted, height: 1.4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Success -----------------------------------------------------------------
  Widget _success(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (context, t, child) => Transform.scale(
              scale: t.clamp(0.0, 1.2),
              child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
            ),
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.goldWash,
                border: Border.all(color: AppColors.champagneGold, width: 1.6),
                boxShadow: [BoxShadow(color: AppColors.champagneGold.withValues(alpha: 0.25), blurRadius: 28, spreadRadius: 2)],
              ),
              child: const Icon(Icons.check_rounded, size: 44, color: AppColors.goldInk),
            ),
          ),
          const SizedBox(height: 28),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              'Thank you!',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: context.responsive(mobile: 26.0, desktop: 34.0),
                fontWeight: FontWeight.w700,
                color: AppColors.cardHeading,
              ),
            ),
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              'Your inquiry has been received. Our team will contact you shortly on WhatsApp.',
              textAlign: TextAlign.center,
              style: AppTypography.body(fontSize: 16, color: AppColors.cardBody, height: 1.65),
            ),
          ),
          const SizedBox(height: 30),
          PrimaryButton(
            label: 'Back to Homepage',
            icon: Icons.home_outlined,
            size: ButtonSize.large,
            onPressed: () {
              final context = this.context;
              _resetAll();
              setState(() {});
              goToSection(context, SiteSection.home);
            },
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => LinkService.email(ContactConfig.email, subject: 'Project inquiry'),
            child: Text(ContactConfig.email, style: AppTypography.body(fontSize: 13.5, color: AppColors.goldInk, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    List<String>? autofill,
    List<TextInputFormatter>? formatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      autofillHints: autofill,
      inputFormatters: formatters,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, size: 20)),
      validator: validator,
    );
  }
}

/// "Step 1 of 2" with a thin gold progress rule.
class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.duration});

  final int step;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final fraction = (step + 1) / _stepCount;
    return Semantics(
      label: 'Step ${step + 1} of $_stepCount',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'STEP ${step + 1} OF $_stepCount',
              style: AppTypography.body(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.goldInk, letterSpacing: 1.6),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.lightGrey, borderRadius: BorderRadius.circular(4)),
                  ),
                  AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    height: 4,
                    width: c.maxWidth * fraction,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(colors: [AppColors.softChampagne, AppColors.champagneGold, AppColors.antiqueGold]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A selectable service card with a checkbox mark. Focusable and keyboard
/// operable (Space / Enter).
class _ChoiceCard extends StatefulWidget {
  const _ChoiceCard({required this.label, required this.selected, required this.onTap, required this.icon});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<_ChoiceCard> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final highlighted = selected || _hover || _focus;
    return Semantics(
      button: true,
      selected: selected,
      checked: selected,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.goldWash : AppColors.cardField,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.champagneGold : (highlighted ? AppColors.goldLine : AppColors.cardBorder),
                width: selected || _focus ? 1.6 : 1,
              ),
              boxShadow: [
                if (highlighted)
                  BoxShadow(color: AppColors.champagneGold.withValues(alpha: selected ? 0.18 : 0.1), blurRadius: 16, offset: const Offset(0, 6)),
              ],
            ),
            child: Row(
              children: [
                Icon(widget.icon, size: 22, color: selected ? AppColors.goldInk : AppColors.cardMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.label,
                    style: AppTypography.body(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: AppColors.cardHeading,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: selected ? AppColors.champagneGold : Colors.transparent,
                    border: Border.all(color: selected ? AppColors.champagneGold : AppColors.softGrey, width: 1.4),
                  ),
                  child: selected ? const Icon(Icons.check_rounded, size: 15, color: AppColors.charcoal) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
