import 'package:flutter/material.dart';

import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../repositories/contact_repository.dart';
import '../../providers/section_navigator.dart';
import '../../services/link_service.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import '../../shared/widgets/social_icon.dart';
import 'contact_form.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key, this.repository = const ApiContactRepository()});

  final ContactRepository repository;

  @override
  Widget build(BuildContext context) {
    const info = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Contact',
          title: "Let's Start a Conversation.",
          lead:
              'Tell us about your idea, project or question. We read every enquiry and '
              'reply with clear next steps.',
        ),
        SizedBox(height: 32),
        Reveal(child: _ContactChannels()),
      ],
    );

    final form = Reveal(
      key: SectionNavigatorScope.read(context).enquiryFormKey,
      delay: const Duration(milliseconds: 120),
      child: FormCard(
        padding: EdgeInsets.all(context.responsive(mobile: 22.0, desktop: 40.0)),
        radius: 28,
        child: ContactForm(repository: repository),
      ),
    );

    return SectionShell(
      // Light, so it stands apart from the beige Why Choose section above.
      background: AppColors.background,
      glowAt: const Alignment(0.9, 0.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (context.isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: info),
                const SizedBox(width: 56),
                Expanded(flex: 7, child: form),
              ],
            )
          else ...[info, const SizedBox(height: 40), form],
        ],
      ),
    );
  }
}

class _ContactChannels extends StatelessWidget {
  const _ContactChannels();

  @override
  Widget build(BuildContext context) {
    const email = ContactConfig.email;
    const whatsapp = ContactConfig.whatsappNumber;
    final social = SocialConfig.links;

    final channels = [
      _Channel(
        icon: Icons.mail_outline_rounded,
        label: 'Email',
        lines: [_ChannelLine(email, () => LinkService.email(email, subject: 'Project enquiry'))],
        color: AppColors.accent,
      ),
      _Channel(
        icon: Icons.call_outlined,
        label: 'Phone',
        lines: [for (final phone in ContactConfig.phones) _ChannelLine(phone, () => LinkService.call(phone))],
        color: AppColors.mint,
      ),
      _Channel(
        icon: Icons.chat_outlined,
        label: 'WhatsApp',
        lines: [
          if (whatsapp != null)
            _ChannelLine(
              'Chat with us',
              () => LinkService.whatsapp(whatsapp, message: 'Hello Yodynix, I would like to discuss a project.'),
            ),
        ],
        color: const Color(0xFF25D366),
      ),
      if (social.isEmpty)
        const _Channel(icon: Icons.public_rounded, label: 'Social Media', lines: [], color: AppColors.accent)
      else if (social.length > 1)
        // One card, one tappable line per profile (like several phone
        // numbers), so the channel grid keeps its layout.
        _Channel(
          icon: Icons.public_rounded,
          label: 'Social Media',
          lines: [
            for (final link in social)
              _ChannelLine(
                link.platform.label,
                () => LinkService.open(link.url),
                leading: BrandSocialIcon(link.platform, size: 18),
              ),
          ],
          color: AppColors.accent,
        )
      else
        _Channel(
          icon: social.first.platform.icon,
          leading: BrandSocialIcon(social.first.platform, size: 42),
          label: social.first.platform.label,
          lines: [_ChannelLine(social.first.handle ?? social.first.platform.label, () => LinkService.open(social.first.url))],
          color: AppColors.accent,
          external: true,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(minItemWidth: 220, maxColumns: 2, spacing: 14, children: channels),
        const SizedBox(height: 14),
        _Channel(
          icon: Icons.location_on_outlined,
          label: 'Office Address',
          lines: const [_ChannelLine(ContactConfig.address, null, wrap: true)],
          color: AppColors.charcoal,
          action: _ChannelLine('Get Directions', () => LinkService.open(ContactConfig.directionsUrl)),
        ),
      ],
    );
  }
}

/// One line of a contact card; tappable when [onTap] is set.
class _ChannelLine {
  const _ChannelLine(this.text, this.onTap, {this.wrap = false, this.leading});

  final String text;
  final VoidCallback? onTap;
  final bool wrap;

  /// Shown before the text, e.g. a social platform's own mark.
  final Widget? leading;
}

class _Channel extends StatelessWidget {
  const _Channel({
    required this.icon,
    required this.label,
    required this.lines,
    required this.color,
    this.action,
    this.leading,
    this.external = false,
  });

  final IconData icon;

  /// Replaces the icon badge, e.g. with a platform's own logo.
  final Widget? leading;

  /// Marks a card that opens another site with an outward arrow.
  final bool external;
  final String label;

  /// Empty until configured in [ContactConfig] / [SocialConfig].
  final List<_ChannelLine> lines;
  final Color color;
  final _ChannelLine? action;

  @override
  Widget build(BuildContext context) {
    // A single link makes the whole card the tap target; several links
    // (e.g. two phone numbers) are tapped individually.
    final cardTap = lines.length == 1 && action == null ? lines.first.onTap : null;
    return HoverCard(
      padding: const EdgeInsets.all(18),
      radius: 18,
      onTap: cardTap,
      child: Row(
        crossAxisAlignment: lines.length > 1 || action != null ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          leading ?? IconBadge(icon: icon, color: color, size: 42),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.body(fontSize: 12.5, color: AppColors.cardMuted, height: 1.3)),
                const SizedBox(height: 3),
                if (lines.isEmpty)
                  Text('Coming soon', style: _valueStyle(AppColors.cardMuted))
                else
                  for (final line in lines)
                    cardTap != null || line.onTap == null
                        ? Text(
                            line.text,
                            maxLines: line.wrap ? null : 1,
                            overflow: line.wrap ? null : TextOverflow.ellipsis,
                            style: _valueStyle(AppColors.cardHeading),
                          )
                        : _LineLink(line: line, color: AppColors.cardHeading),
                if (action != null) ...[
                  const SizedBox(height: 8),
                  _LineLink(line: action!, color: AppColors.cardAccent, icon: Icons.north_east_rounded),
                ],
              ],
            ),
          ),
          if (external) ...[
            const SizedBox(width: 8),
            Icon(Icons.north_east_rounded, size: 16, color: AppColors.cardAccent.withValues(alpha: 0.85)),
          ],
        ],
      ),
    );
  }
}

TextStyle _valueStyle(Color color) => AppTypography.body(fontSize: 14.5, fontWeight: FontWeight.w600, color: color, height: 1.45);

class _LineLink extends StatefulWidget {
  const _LineLink({required this.line, required this.color, this.icon});

  final _ChannelLine line;
  final Color color;
  final IconData? icon;

  @override
  State<_LineLink> createState() => _LineLinkState();
}

class _LineLinkState extends State<_LineLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = _hover ? AppColors.cardAccent : widget.color;
    return Semantics(
      link: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.line.onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.line.leading case final leading?) ...[leading, const SizedBox(width: 8)],
              Flexible(
                child: Text(widget.line.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: _valueStyle(color)),
              ),
              if (widget.icon != null) ...[const SizedBox(width: 4), Icon(widget.icon, size: 15, color: color)],
            ],
          ),
        ),
      ),
    );
  }
}
