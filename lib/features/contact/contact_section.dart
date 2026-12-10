import 'package:flutter/material.dart';

import '../../core/constants/site_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/social_link.dart';
import '../../repositories/contact_repository.dart';
import '../../providers/section_navigator.dart';
import '../../services/link_service.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import '../../shared/widgets/social_icon.dart';
import 'contact_wizard.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({
    super.key,
    this.repository = const ApiContactRepository(),
  });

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
        padding: EdgeInsets.all(
          context.responsive(mobile: 22.0, desktop: 40.0),
        ),
        radius: 28,
        child: ContactWizard(repository: repository),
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
          else ...[
            info,
            const SizedBox(height: 40),
            form,
          ],
        ],
      ),
    );
  }
}

class _ContactChannels extends StatelessWidget {
  const _ContactChannels();

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _build);

  Widget _build(BuildContext context, BoxConstraints constraints) {
    // The Social Media / Office Address pair sit two to a row from 454px up
    // (see ResponsiveGrid); when each card is under ~300px, stack icon over text.
    final stacked =
        constraints.maxWidth >= 454 && (constraints.maxWidth - 14) / 2 < 300;
    const email = ContactConfig.email;
    const whatsapp = ContactConfig.whatsappNumber;
    final social = SocialConfig.links;

    final channels = [
      _Channel(
        icon: Icons.mail_outline_rounded,
        label: 'Email',
        lines: [
          _ChannelLine(
            email,
            () => LinkService.email(email, subject: 'Project enquiry'),
          ),
        ],
        color: AppColors.accent,
      ),
      _Channel(
        icon: Icons.call_outlined,
        label: 'Phone',
        lines: [
          for (final phone in ContactConfig.phones)
            _ChannelLine(phone, () => LinkService.call(phone)),
        ],
        color: AppColors.mint,
      ),
      if (whatsapp != null)
        _Channel(
          icon: Icons.chat_outlined,
          label: 'WhatsApp',
          lines: [
            _ChannelLine(
              'Chat with us',
              () => LinkService.whatsapp(
                whatsapp,
                message: 'Hello Yodynix, I would like to discuss a project.',
              ),
            ),
          ],
          color: const Color(0xFF25D366),
        ),
    ];

    // Sits beside the office address; both cards share one equal-height row.
    final socialChannel = _SocialCard(links: social, stacked: stacked);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResponsiveGrid(
          minItemWidth: 220,
          maxColumns: 2,
          spacing: 14,
          children: channels,
        ),
        const SizedBox(height: 14),
        // Equal width and height side by side; one column on phones.
        ResponsiveGrid(
          minItemWidth: 220,
          maxColumns: 2,
          spacing: 14,
          children: [
            socialChannel,
            _Channel(
              icon: Icons.location_on_outlined,
              label: 'Office Address',
              stacked: stacked,
              lines: const [
                _ChannelLine(ContactConfig.address, null, wrap: true),
              ],
              color: AppColors.charcoal,
              action: _ChannelLine(
                'Get Directions',
                () => LinkService.open(ContactConfig.directionsUrl),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One line of a contact card; tappable when [onTap] is set.
class _ChannelLine {
  const _ChannelLine(this.text, this.onTap, {this.wrap = false});

  final String text;
  final VoidCallback? onTap;
  final bool wrap;
}

class _Channel extends StatelessWidget {
  const _Channel({
    required this.icon,
    required this.label,
    required this.lines,
    required this.color,
    this.action,
    this.stacked = false,
  });

  final IconData icon;

  /// Puts the icon above the text so long lines keep the full width (the
  /// Social Media / Office Address pair, when their cards are narrow).
  final bool stacked;
  final String label;

  /// Empty until configured in [ContactConfig] / [SocialConfig].
  final List<_ChannelLine> lines;
  final Color color;
  final _ChannelLine? action;

  @override
  Widget build(BuildContext context) {
    // A single link makes the whole card the tap target; several links
    // (e.g. two phone numbers) are tapped individually.
    final cardTap = lines.length == 1 && action == null
        ? lines.first.onTap
        : null;
    return HoverCard(
      padding: const EdgeInsets.all(18),
      radius: 18,
      onTap: cardTap,
      child: Builder(
        builder: (context) {
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTypography.body(
                  fontSize: 12.5,
                  color: AppColors.cardMuted,
                  height: 1.3,
                ),
              ),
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
                _LineLink(
                  line: action!,
                  color: AppColors.cardAccent,
                  icon: Icons.north_east_rounded,
                ),
              ],
            ],
          );
          final badge = IconBadge(icon: icon, color: color, size: 42);
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [badge, const SizedBox(height: 14), details],
            );
          }
          return Row(
            crossAxisAlignment: lines.length > 1 || action != null
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              badge,
              const SizedBox(width: 14),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }
}

TextStyle _valueStyle(Color color) => AppTypography.body(
  fontSize: 14.5,
  fontWeight: FontWeight.w600,
  color: color,
  height: 1.45,
);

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
              Flexible(
                child: Text(
                  widget.line.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _valueStyle(color),
                ),
              ),
              if (widget.icon != null) ...[
                const SizedBox(width: 4),
                Icon(widget.icon, size: 15, color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Connect With Us": the social profiles in one horizontal row, each with its
/// own mark and name. Shares its frame and heading rhythm with the Office
/// Address card beside it ([stacked] puts the badge above the text, as there).
class _SocialCard extends StatelessWidget {
  const _SocialCard({required this.links, required this.stacked});

  final List<SocialLink> links;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final badge = IconBadge(
      icon: Icons.public_rounded,
      color: AppColors.accent,
      size: 42,
    );
    final heading = Text(
      'Connect With Us',
      style: _valueStyle(AppColors.cardHeading),
    );
    final row = links.isEmpty
        ? Text('Coming soon', style: _valueStyle(AppColors.cardMuted))
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final link in links)
                Expanded(child: _SocialLinkTile(link: link)),
            ],
          );

    return HoverCard(
      padding: const EdgeInsets.all(18),
      radius: 18,
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge,
                const SizedBox(height: 14),
                heading,
                const SizedBox(height: 10),
                row,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                badge,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [heading, const SizedBox(height: 10), row],
                  ),
                ),
              ],
            ),
    );
  }
}

/// One profile: brand mark above its name, lifting gently and warming to gold
/// on hover or keyboard focus.
class _SocialLinkTile extends StatefulWidget {
  const _SocialLinkTile({required this.link});

  final SocialLink link;

  @override
  State<_SocialLinkTile> createState() => _SocialLinkTileState();
}

class _SocialLinkTileState extends State<_SocialLinkTile> {
  bool _hover = false;
  bool _focus = false;

  void _open() => LinkService.open(widget.link.url);

  @override
  Widget build(BuildContext context) {
    final active = _hover || _focus;
    final name = widget.link.platform.label;
    return Semantics(
      link: true,
      label: name,
      excludeSemantics: true,
      onTap: _open,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _open();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _open,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, active ? -3 : 0, 0),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(
              color: active ? AppColors.goldWash : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _focus ? AppColors.champagneGold : Colors.transparent,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandSocialIcon(widget.link.platform, size: 26),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active ? AppColors.cardAccent : AppColors.cardBody,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
