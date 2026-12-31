import 'package:announcements_domain/announcements_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// An announcement Today already showed, in full, from its row in the
/// notification center. Pops with whether its button was tapped.
class AnnouncementSheet extends StatelessWidget {
  /// Creates the sheet for [announcement].
  const AnnouncementSheet({
    required this.announcement,
    this.actionLabel,
    super.key,
  });

  /// What it says.
  final Announcement announcement;

  /// The button to what it's about, or `null` for only "Got it". Not always
  /// [Announcement.actionLabel]: one that needs no button on Today can have
  /// one here.
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final type = context.steadyType;
    return SteadySheet(
      key: const Key('announcementSheet'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: SteadyTortoise(size: 84, animateStones: false)),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                announcement.title,
                style: type.cardTitle,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              announcement.body,
              style: type.body,
              textAlign: TextAlign.center,
            ),
            if (announcement.signedBy case final name?) ...[
              const SizedBox(height: 8),
              Text(
                name,
                style: type.body.copyWith(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            if (actionLabel case final label?) ...[
              _button(
                PrimaryButton(
                  key: const Key('announcementSheetOpen'),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Center(
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _button(
                OutlineButton(
                  key: const Key('announcementSheetClose'),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Center(
                    child: Text('Close', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ] else
              _button(
                PrimaryButton(
                  key: const Key('announcementSheetClose'),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Center(
                    child: Text('Got it', textAlign: TextAlign.center),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _button(Widget child) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: child,
  );
}

/// Shows [AnnouncementSheet] over everything. Whether its button was tapped;
/// closing it any other way is a no.
Future<bool> showAnnouncementSheet(
  BuildContext context, {
  required Announcement announcement,
  String? actionLabel,
}) async =>
    await showSteadySheet<bool>(
      context,
      AnnouncementSheet(announcement: announcement, actionLabel: actionLabel),
    ) ??
    false;
