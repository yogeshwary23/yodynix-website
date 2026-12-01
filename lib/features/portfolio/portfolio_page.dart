import 'package:flutter/material.dart';

import '../../core/routing/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/responsive.dart';
import '../../models/service_page.dart';
import '../../models/site_section.dart';
import '../../repositories/content/portfolio_content.dart';
import '../../repositories/content/service_pages_content.dart';
import '../../repositories/content/services_content.dart';
import '../../repositories/content/work_content.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/layouts/subpage_scaffold.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/reveal.dart';
import '../../shared/widgets/section_widgets.dart';
import 'portfolio_widgets.dart';
import 'work_widgets.dart';

/// A demonstration project with the id of the service it belongs to.
typedef _DemoEntry = ({SampleProject project, String serviceId});

/// Working demos, concepts or both, within the demo library.
enum _DemoKind { all, working, concept }

/// `/portfolio` (formerly Our Work and Demo Projects): every project on one
/// page. Client websites and software and YODYNIX products come first, each
/// card marked Completed, In Progress or Demo; the demo and concept library
/// from the service pages follows, every card marked as a demo. A status
/// filter at the top narrows both.
class PortfolioPage extends StatefulWidget {
  const PortfolioPage({super.key});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage> {
  /// Library projects already shown as a product card above (ClinicDesk
  /// HMS) are left out, so no project is listed twice.
  static final List<_DemoEntry> _demos = [
    for (final service in ServicesContent.services)
      for (final project in ServicePagesContent.of(service).projects)
        if (!WorkContent.projects.any((w) => w.route != null && w.route == project.demoRoute))
          (project: project, serviceId: service.id),
  ];

  /// Null shows every project.
  ProjectStatus? _status;

  /// Index into [PortfolioContent.filters].
  int _area = 0;
  _DemoKind _kind = _DemoKind.all;

  List<WorkProject> get _work => [
    for (final p in WorkContent.projects)
      if (_status == null || p.status == _status) p,
  ];

  List<_DemoEntry> get _visibleDemos {
    final services = PortfolioContent.filters[_area].$2;
    return [
      for (final e in _demos)
        if ((services.isEmpty || services.contains(e.serviceId)) &&
            (_kind == _DemoKind.all || (_kind == _DemoKind.working) == e.project.hasDemo))
          e,
    ];
  }

  /// Every library project is a demo, so it counts toward All and Demo.
  int _count(ProjectStatus? s) =>
      WorkContent.projects.where((p) => s == null || p.status == s).length +
      (s == null || s == ProjectStatus.demo ? _demos.length : 0);

  @override
  Widget build(BuildContext context) {
    final work = _work;
    final showDemos = _status == null || _status == ProjectStatus.demo;
    return SubpageScaffold(
      title: 'Portfolio',
      description:
          'YODYNIX portfolio: corporate websites, e-commerce, ERP and healthcare software built for '
          'clients, plus working demos and concept projects for every service, each marked Completed, '
          'In Progress or Demo.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionShell(
            background: AppColors.pearlWhite,
            topPadding: context.responsive(mobile: 36.0, desktop: 64.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(eyebrow: WorkContent.eyebrow, title: WorkContent.heading, lead: WorkContent.lead, centered: true),
                const SizedBox(height: 32),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in <ProjectStatus?>[null, ...ProjectStatus.values])
                      _FilterPill(
                        label: '${s?.label ?? 'All Projects'} (${_count(s)})',
                        selected: _status == s,
                        onTap: () => setState(() => _status = s),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                AnimatedSwitcher(
                  duration: AppMotion.lift,
                  child: ResponsiveGrid(
                    key: ValueKey(_status),
                    minItemWidth: 320,
                    maxColumns: 3,
                    spacing: 24,
                    // No per-card Reveal: a filter change swaps in a new grid
                    // that must show at once, and the switcher fades it in.
                    children: [for (final p in work) WorkCard(project: p)],
                  ),
                ),
              ],
            ),
          ),
          if (showDemos) _demoLibrary(context),
          SectionShell(
            background: AppColors.pearlWhite,
            child: Column(
              children: [
                const SectionHeader(
                  eyebrow: 'Start a Project',
                  title: 'Want Your Business on This Page Next?',
                  lead: 'Tell us what you want to build. We will reply with clear next steps, a realistic timeline and an honest estimate.',
                  centered: true,
                ),
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    PrimaryButton(label: "Let's Talk", onPressed: () => goToSection(context, SiteSection.contact, showForm: true)),
                    SecondaryButton(
                      label: 'Industries We Serve',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => openRoute(context, AppRoutes.industries),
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

  /// The demo and concept projects from the service pages, filtered by area
  /// and kind. Each card opens the project's page (`/portfolio/<slug>`).
  Widget _demoLibrary(BuildContext context) {
    final visible = _visibleDemos;
    return SectionShell(
      background: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(eyebrow: PortfolioContent.eyebrow, title: PortfolioContent.heading, lead: PortfolioContent.lead, centered: true),
          const SizedBox(height: 24),
          const Center(child: _Disclosure()),
          const SizedBox(height: 28),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, (label, _)) in PortfolioContent.filters.indexed)
                _FilterPill(label: label, selected: _area == i, onTap: () => setState(() => _area = i)),
            ],
          ),
          const SizedBox(height: 16),
          Center(child: _KindToggle(value: _kind, onChanged: (k) => setState(() => _kind = k))),
          const SizedBox(height: 14),
          Text(
            '${visible.length} ${visible.length == 1 ? 'project' : 'projects'}',
            textAlign: TextAlign.center,
            style: AppTypography.body(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
          ),
          const SizedBox(height: 28),
          AnimatedSwitcher(
            duration: AppMotion.lift,
            child: visible.isEmpty
                ? Padding(
                    key: const ValueKey('empty'),
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'No projects match these filters yet.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body(fontSize: 15, color: AppColors.muted),
                    ),
                  )
                : ResponsiveGrid(
                    key: ValueKey('$_area-$_kind'),
                    minItemWidth: 440,
                    maxColumns: 2,
                    spacing: 28,
                    children: [
                      for (final (i, e) in visible.indexed)
                        Reveal(
                          delay: Duration(milliseconds: 90 * (i % 2)),
                          child: ProjectCard(project: e.project),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// The statement every visitor must see: the library holds demonstrations,
/// not client engagements.
class _Disclosure extends StatelessWidget {
  const _Disclosure();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 680),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.goldLine),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.info_outline_rounded, size: 17, color: AppColors.accent),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              PortfolioContent.disclosure,
              style: AppTypography.body(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.hover,
            curve: AppMotion.ease,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.buttonGold : null,
              color: selected ? null : AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: selected ? AppColors.champagneGold : AppColors.cardBorder),
            ),
            child: Text(
              label,
              style: AppTypography.body(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.onPrimary : AppColors.ink,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// All / Working demos / Concepts, as a quiet segmented control.
class _KindToggle extends StatelessWidget {
  const _KindToggle({required this.value, required this.onChanged});

  final _DemoKind value;
  final ValueChanged<_DemoKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (kind, label) in const [
            (_DemoKind.all, 'All demos'),
            (_DemoKind.working, 'Working demos'),
            (_DemoKind.concept, 'Concepts'),
          ])
            Semantics(
              button: true,
              selected: value == kind,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => onChanged(kind),
                  child: AnimatedContainer(
                    duration: AppMotion.hover,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: value == kind ? AppColors.goldWash : null,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: value == kind ? AppColors.goldLine : Colors.transparent),
                    ),
                    child: Text(
                      label,
                      style: AppTypography.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: value == kind ? AppColors.accentDeep : AppColors.slate,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
