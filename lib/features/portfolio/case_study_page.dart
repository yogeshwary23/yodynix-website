import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/site_section.dart';
import '../../repositories/content/industries_content.dart';
import '../../repositories/content/services_content.dart';
import '../../repositories/content/work_content.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/layouts/subpage_scaffold.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/cards.dart';
import '../../shared/widgets/premium.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import 'portfolio_widgets.dart';
import 'work_widgets.dart';

/// `/portfolio/<slug>`: one client project's case study: overview, what was
/// built, key features, the services and sector it belongs to, and other
/// client work. It records only what was delivered; no results or
/// testimonials are implied.
class CaseStudyPage extends StatelessWidget {
  const CaseStudyPage({super.key, required this.project});

  /// A project with a [WorkProject.caseStudy].
  final WorkProject project;

  @override
  Widget build(BuildContext context) {
    final study = project.caseStudy!;
    final services = [for (final id in study.serviceIds) ServicesContent.byId(id)];
    final industry = IndustriesContent.byId(project.industryId);
    final others = [
      for (final p in WorkContent.projects)
        if (p.id != project.id && p.caseStudy != null) p,
    ].take(3).toList();
    return SubpageScaffold(
      title: '${project.name} Case Study',
      description: project.summary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(project: project),
          SectionShell(
            background: AppColors.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsiveGrid(
                  minItemWidth: 340,
                  maxColumns: 2,
                  spacing: 24,
                  children: [
                    Reveal(child: _Overview(paragraphs: study.overview)),
                    Reveal(delay: const Duration(milliseconds: 80), child: _Scope(items: study.scope)),
                  ],
                ),
                SizedBox(height: context.responsive(mobile: 40.0, desktop: 56.0)),
                Reveal(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final f in project.features) TagChip(f)],
                  ),
                ),
              ],
            ),
          ),
          SectionShell(
            background: AppColors.pearlWhite,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  eyebrow: 'Services Used',
                  title: 'How We Built It',
                  lead: industry == null
                      ? 'The YODYNIX services behind this project.'
                      : 'The YODYNIX services behind this project, and more on what we build for ${industry.name.toLowerCase()}.',
                  centered: true,
                ),
                const SizedBox(height: 32),
                ResponsiveGrid(
                  minItemWidth: 260,
                  maxColumns: 3,
                  spacing: 20,
                  children: [
                    for (final s in services)
                      HoverCard(
                        onTap: () => openServicePage(context, s),
                        semanticLabel: s.title,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GoldIconTile(icon: s.icon, size: 48),
                            const SizedBox(height: 16),
                            Text(s.title, style: AppTypography.display(fontSize: 19, color: AppColors.cardHeading, height: 1.3)),
                            const SizedBox(height: 8),
                            Text(s.summary, style: AppTypography.body(fontSize: 14.5, color: AppColors.cardBody, height: 1.65)),
                          ],
                        ),
                      ),
                  ],
                ),
                if (industry != null) ...[
                  const SizedBox(height: 28),
                  Center(
                    child: SecondaryButton(
                      label: industry.name,
                      icon: industry.icon,
                      onPressed: () => openRoute(context, AppRoutes.industry(industry.id)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (others.isNotEmpty)
            SectionShell(
              background: AppColors.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(eyebrow: 'More Client Work', title: 'Other Projects', centered: true),
                  const SizedBox(height: 32),
                  ResponsiveGrid(
                    minItemWidth: 320,
                    maxColumns: 3,
                    spacing: 24,
                    children: [for (final p in others) WorkCard(project: p, compact: true)],
                  ),
                ],
              ),
            ),
          SectionShell(
            background: AppColors.pearlWhite,
            child: Column(
              children: [
                const SectionHeader(
                  eyebrow: 'Next Steps',
                  title: 'Planning Something Similar?',
                  lead: 'Tell us what your business needs and we will reply with clear next steps, a realistic timeline and an honest estimate.',
                  centered: true,
                ),
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    PrimaryButton(
                      label: "Let's Talk",
                      onPressed: () => goToSection(context, SiteSection.contact, enquiryService: services.firstOrNull?.title, showForm: true),
                    ),
                    SecondaryButton(
                      label: 'Back to Portfolio',
                      icon: Icons.grid_view_rounded,
                      onPressed: () => openRoute(context, AppRoutes.portfolio),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.project});

  final WorkProject project;

  @override
  Widget build(BuildContext context) {
    final p = project;
    final desktop = context.isDesktop;
    final hasLink = p.url != null || p.route != null;
    final image = p.image;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(status: p.status),
              ProjectTag(p.category),
              ProjectTag(p.industry),
              if (p.location case final location?) ProjectTag(location),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Reveal(
          delay: const Duration(milliseconds: 80),
          child: Semantics(
            header: true,
            child: GradientText(
              p.name,
              style: AppTypography.display(fontSize: context.responsive(mobile: 38.0, tablet: 48.0, desktop: 60.0), fontWeight: FontWeight.w800, height: 1.05),
              gradient: AppColors.metallicGoldText,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Reveal(
          delay: const Duration(milliseconds: 140),
          child: Text(
            p.summary,
            style: AppTypography.body(fontSize: context.responsive(mobile: 16.0, desktop: 18.0), height: 1.75, color: AppColors.body),
          ),
        ),
        const SizedBox(height: 28),
        Reveal(
          delay: const Duration(milliseconds: 200),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (hasLink)
                PrimaryButton(
                  label: p.linkLabel,
                  icon: p.url != null ? Icons.open_in_new_rounded : Icons.play_arrow_rounded,
                  onPressed: () => openWorkLink(context, p),
                ),
              (hasLink ? SecondaryButton.new : PrimaryButton.new)(
                label: 'Discuss a Similar Project',
                icon: Icons.mail_outline_rounded,
                onPressed: () => goToSection(context, SiteSection.contact, showForm: true),
              ),
            ],
          ),
        ),
        if (!hasLink && p.linkNote != null) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(p.linkNote!, style: AppTypography.body(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
              ),
            ],
          ),
        ],
      ],
    );
    final visual = Reveal(
      delay: const Duration(milliseconds: 120),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.xl), boxShadow: premiumCardShadow(lifted: true)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: image != null
                ? Image.asset(
                    image,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    semanticLabel: 'Screenshot of the ${p.name} ${p.category.toLowerCase()}',
                  )
                : WorkPlaceholder(icon: p.icon),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.pearlWhite, Color(0xFFF4EDE1)],
        ),
      ),
      child: SectionShell(
        background: Colors.transparent,
        topPadding: context.responsive(mobile: 32.0, desktop: 64.0),
        bottomPadding: context.responsive(mobile: 40.0, desktop: 72.0),
        child: desktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 9, child: copy),
                  const SizedBox(width: 48),
                  Expanded(flex: 11, child: visual),
                ],
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [copy, const SizedBox(height: 28), visual]),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.paragraphs});

  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.responsive(mobile: 22.0, desktop: 36.0)),
      decoration: premiumGlassCard(lifted: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RuleEyebrow('Overview'),
          const SizedBox(height: 20),
          for (final (i, text) in paragraphs.indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            Text(text, style: AppTypography.body(fontSize: 15.5, height: 1.75, color: AppColors.body)),
          ],
        ],
      ),
    );
  }
}

class _Scope extends StatelessWidget {
  const _Scope({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(context.responsive(mobile: 22.0, desktop: 36.0)),
      decoration: premiumGlassCard(lifted: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RuleEyebrow('What We Built'),
          const SizedBox(height: 20),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.buttonGold),
                    child: const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: AppTypography.body(fontSize: 15, color: AppColors.ink, height: 1.5))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
