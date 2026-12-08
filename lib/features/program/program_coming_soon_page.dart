import 'package:flutter/material.dart';

import '../../app.dart';
import '../../widgets/common.dart';
import '../../widgets/page_scaffold.dart';

/// Shown in the Program tab while [Features.program] is off.
class ProgramComingSoonPage extends StatelessWidget {
  const ProgramComingSoonPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PageScaffold(
      title: l10n.navProgram,
      children: [
        EmptyState(
          key: const Key('program_coming_soon'),
          icon: Icons.calendar_month_rounded,
          title: l10n.programComingSoonTitle,
          message: l10n.programComingSoonBody,
        ),
      ],
    );
  }
}
