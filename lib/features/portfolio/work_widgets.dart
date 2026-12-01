import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../repositories/content/work_content.dart';
import '../../services/link_service.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/widgets/cards.dart';

/// Opens a project: its live site or demo when it has one.
void openWorkLink(BuildContext context, WorkProject project) {
  final url = project.url;
  final route = project.route;
  if (url != null) {
    LinkService.open(url);
  } else if (route != null) {
    openRoute(context, route);
  }
}

/// Opens a project's case study, or its live site or demo when it has none.
void openWork(BuildContext context, WorkProject project) {
  final caseStudy = project.caseStudyRoute;
  if (caseStudy != null) {
    openRoute(context, caseStudy);
  } else {
    openWorkLink(context, project);
  }
}

/// A Portfolio project card: screenshot with its status, industry and
/// category, summary, features, and buttons for the case study and the live
/// site or demo. Used on the Portfolio, the homepage and the case studies.
class WorkCard extends StatelessWidget {
  const WorkCard({super.key, required this.project, this.compact = false});

  final WorkProject project;

  /// Hides the feature chips, for the homepage preview.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = project;
    final hasLink = p.url != null || p.route != null;
    final image = p.image;
    final meta = [p.industry, ?p.location].join('  ·  ').toUpperCase();

    return HoverCard(
      padding: EdgeInsets.zero,
      onTap: hasLink || p.caseStudy != null ? () => openWork(context, p) : null,
      semanticLabel: '${p.name}, ${p.category}. Status: ${p.status.label}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (image != null)
                  Image.asset(
                    image,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: 800,
                    semanticLabel: 'Screenshot of the ${p.name} ${p.category.toLowerCase()}',
                  )
                else
                  WorkPlaceholder(icon: p.icon),
                Positioned(left: 14, top: 14, child: StatusBadge(status: p.status)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meta,
                    style: AppTypography.body(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cardAccent,
                      letterSpacing: 1.2,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(p.name, style: AppTypography.display(fontSize: 21, color: AppColors.cardHeading, height: 1.25)),
                  const SizedBox(height: 4),
                  Text(
                    p.category,
                    style: AppTypography.body(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.cardMuted, height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  Text(p.summary, style: AppTypography.body(fontSize: 14.5, color: AppColors.cardBody, height: 1.65)),
                  if (!compact) ...[
                    const SizedBox(height: 14),
                    Wrap(spacing: 6, runSpacing: 6, children: [for (final f in p.features) TagChip(f)]),
                  ],
                  const Spacer(),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 18,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (p.caseStudyRoute case final route?)
                        _CardAction(label: 'View Case Study', icon: Icons.arrow_forward_rounded, onTap: () => openRoute(context, route)),
                      if (hasLink)
                        _CardAction(
                          label: p.linkLabel,
                          icon: p.url != null ? Icons.open_in_new_rounded : Icons.arrow_forward_rounded,
                          onTap: () => openWorkLink(context, p),
                        )
                      else if (p.linkNote case final note?)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.cardMuted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                note,
                                style: AppTypography.body(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.cardMuted, height: 1.3),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A text button on a [WorkCard]; its own tap target, inside the card's.
class _CardAction extends StatelessWidget {
  const _CardAction({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppTypography.body(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.cardAccent, height: 1.3),
                ),
                const SizedBox(width: 6),
                Icon(icon, size: 16, color: AppColors.cardAccent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Completed, In Progress or Demo, as a pill over a project's screenshot.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ProjectStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color ink, Color? dot) = switch (status) {
      ProjectStatus.completed => (const Color(0xFF2E6B3F), AppColors.white, const Color(0xFF9BE3A9)),
      ProjectStatus.inProgress => (AppColors.champagneGold, AppColors.onPrimary, null),
      ProjectStatus.demo => (AppColors.white, AppColors.goldInk, null),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: status == ProjectStatus.demo ? Border.all(color: AppColors.goldLine) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 6),
          ],
          Text(
            status.label.toUpperCase(),
            style: AppTypography.body(fontSize: 10.5, fontWeight: FontWeight.w700, color: ink, letterSpacing: 1, height: 1.2),
          ),
        ],
      ),
    );
  }
}

/// Stands in for a screenshot of private software.
class WorkPlaceholder extends StatelessWidget {
  const WorkPlaceholder({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.goldWash,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: AppColors.goldInk),
          const SizedBox(height: 10),
          Text(
            'Screens shared on request',
            style: AppTypography.body(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.goldInk, height: 1.2),
          ),
        ],
      ),
    );
  }
}
