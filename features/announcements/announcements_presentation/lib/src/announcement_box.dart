import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:announcements_domain/announcements_domain.dart';
import 'package:announcements_presentation/src/current_announcement.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Today's announcement: the tortoise, facing the text, in a box that
/// floats above the tab bar (the in-app dialogue box from #211's mockups).
/// Renders nothing when there's no announcement.
///
/// Its action button calls [onOpen] with the announcement, after it's
/// recorded as seen; the app decides where that goes. "Not now" just
/// records it, and so does "Got it", the one button of an announcement with
/// no action. Either way it never shows again on this device.
///
/// The tortoise keeps its one calm face (CLAUDE.md §5, "The mascot"). The
/// box is one small fixed blur region, like the tab bar (#64).
class AnnouncementBox extends ConsumerWidget {
  /// Creates the box.
  const AnnouncementBox({required this.onOpen, super.key});

  /// Called with the announcement when its action button is tapped.
  final void Function(Announcement announcement) onOpen;

  /// The tortoise's height in the box: at the small-form threshold, so it
  /// carries its three stones.
  static const double tortoiseSize = SteadyTortoise.smallFormBelow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final announcement = ref.watch(currentAnnouncementProvider).value;
    if (announcement == null) return const SizedBox.shrink();
    final controller = ref.read(currentAnnouncementProvider.notifier);

    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        key: const Key('announcementBox'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(SteadyRadii.card)),
          boxShadow: [FloatingSurface.shadow(context)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(SteadyRadii.card),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: FloatingSurface.blurSigma,
              sigmaY: FloatingSurface.blurSigma,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.steadyColors.floatingFill,
                borderRadius: BorderRadius.circular(SteadyRadii.card),
                border: Border.all(
                  color: context.steadyColors.glassControlBorder,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    const _Portrait(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'NEW IN STEADY',
                            style: context.steadyType.eyebrow,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            announcement.title,
                            key: const Key('announcementTitle'),
                            style: context.steadyType.cardTitle.copyWith(
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            announcement.body,
                            style: context.steadyType.body,
                          ),
                          if (announcement.signedBy case final name?) ...[
                            const SizedBox(height: 4),
                            Text(
                              name,
                              key: const Key('announcementSignedBy'),
                              style: context.steadyType.body.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (announcement.actionLabel
                                  case final label?) ...[
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  child: PrimaryButton(
                                    key: const Key('announcementOpen'),
                                    onPressed: () => unawaited(
                                      controller.openAnnouncement().then((a) {
                                        if (a != null) onOpen(a);
                                      }),
                                    ),
                                    child: Text(label),
                                  ),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  child: GhostButton(
                                    key: const Key('announcementDismiss'),
                                    onPressed: () => unawaited(
                                      controller.dismissAnnouncement(),
                                    ),
                                    child: const Text('Not now'),
                                  ),
                                ),
                              ] else
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  child: PrimaryButton(
                                    key: const Key('announcementDismiss'),
                                    onPressed: () => unawaited(
                                      controller.dismissAnnouncement(),
                                    ),
                                    child: const Text('Got it'),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tortoise's portrait frame: the coach card's teal tint, the tortoise
/// standing at its foot, facing right toward the text.
class _Portrait extends StatelessWidget {
  const _Portrait();

  @override
  Widget build(BuildContext context) {
    const size = AnnouncementBox.tortoiseSize;
    return Container(
      width: SteadyTortoise.widthFor(size) + 12,
      height: size + 16,
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: context.steadyColors.coachCardFill,
        borderRadius: BorderRadius.circular(SteadyRadii.tile),
        border: Border.all(color: context.steadyColors.coachCardBorder),
      ),
      child: const SteadyTortoise(size: size, animateStones: false),
    );
  }
}
