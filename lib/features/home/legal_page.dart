import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/site_section.dart';
import '../../repositories/content/legal_content.dart';
import '../../shared/layouts/navigation_actions.dart';
import '../../shared/layouts/subpage_scaffold.dart';
import '../../shared/widgets/buttons.dart';
import '../../shared/widgets/section_widgets.dart';

/// Privacy Policy and Terms & Conditions, from [LegalContent]. A title with
/// no document falls back to a short "being prepared" notice.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final doc = LegalContent.byTitle(title);
    return SubpageScaffold(
      title: title,
      description: doc?.description,
      child: SectionShell(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Legal'),
              const SizedBox(height: 18),
              Semantics(header: true, child: Text(title, style: AppTypography.display(fontSize: 40))),
              const SizedBox(height: 10),
              if (doc != null) ...[
                Text('Last updated: ${LegalContent.lastUpdated}', style: AppTypography.body(fontSize: 14, color: AppColors.muted)),
                const SizedBox(height: 22),
                Text(doc.intro, style: AppTypography.body(fontSize: 17)),
                for (final section in doc.sections) ...[
                  const SizedBox(height: 30),
                  Semantics(header: true, child: Text(section.heading, style: AppTypography.display(fontSize: 21, height: 1.3))),
                  const SizedBox(height: 10),
                  for (final para in section.paragraphs)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10, left: para.startsWith('• ') ? 4 : 0),
                      child: para.startsWith('• ')
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('•  ', style: AppTypography.body(fontSize: 16, color: AppColors.accent)),
                                Expanded(child: Text(para.substring(2), style: AppTypography.body(fontSize: 16))),
                              ],
                            )
                          : Text(para, style: AppTypography.body(fontSize: 16)),
                    ),
                ],
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  'Our $title is being prepared and will be published on this page. '
                  'If you have any questions in the meantime, please get in touch through the enquiry form.',
                  style: AppTypography.body(fontSize: 17),
                ),
              ],
              const SizedBox(height: 32),
              PrimaryButton(label: 'Contact Us', onPressed: () => goToSection(context, SiteSection.contact)),
            ],
          ),
        ),
      ),
    );
  }
}
