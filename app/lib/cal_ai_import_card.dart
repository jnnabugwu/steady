/// Settings' "Cal AI import" card (#370): the way in to the PDF import, now
/// that it's no longer on the + sheet or Week's header.
///
/// In the app layer, like `SampleDataCard`: the settings screen takes it as
/// one of its `sections`, and the router wires `onImportRequested` to the
/// same `/import` route as before (CLAUDE.md §5). Callbacks only.
library;

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Cal AI import": one line on what it does and an "Import Cal AI PDF"
/// button.
class CalAiImportCard extends StatelessWidget {
  /// Creates the card.
  const CalAiImportCard({required this.onImportRequested, super.key});

  /// "Import Cal AI PDF" was pressed.
  final VoidCallback onImportRequested;

  @override
  Widget build(BuildContext context) {
    return SteadyCard(
      key: const Key('calAiImportCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cal AI import', style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          Text(
            'Bring in days from a Cal AI PDF export. It’s read on this '
            'iPhone, and nothing is uploaded.',
            style: context.steadyType.body,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: OutlineButton(
              key: const Key('calAiImportButton'),
              leading: const Icon(LucideIcons.fileUp),
              onPressed: onImportRequested,
              child: const Text('Import Cal AI PDF'),
            ),
          ),
        ],
      ),
    );
  }
}
