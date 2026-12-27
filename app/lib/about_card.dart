import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';

/// Open Food Facts, whose product data a scanned barcode (#238) or a food
/// search (#285) comes from.
final Uri openFoodFactsUrl = Uri.parse('https://world.openfoodfacts.org');

/// The "About" section of Settings: credits for data Steady shows from
/// others. Today, Open Food Facts' product data, which its licence (the
/// Open Database License) asks to be credited. Shown where food logging is
/// (the iPhone).
///
/// If the link can't be opened, the address is shown so it can still be
/// typed or copied.
class AboutCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const AboutCard({super.key});

  @override
  ConsumerState<AboutCard> createState() => _AboutCardState();
}

class _AboutCardState extends ConsumerState<AboutCard> {
  var _failed = false;

  Future<void> _open() async {
    bool opened;
    try {
      opened = await ref.read(appLinkOpenerProvider)(openFoodFactsUrl);
    } on Object {
      opened = false;
    }
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    return SteadyCard(
      key: const Key('aboutCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About', style: context.steadyType.cardTitle),
          const SizedBox(height: 8),
          Text(
            'Product data for scanned barcodes and food searches comes from '
            'Open Food Facts. © Open Food Facts contributors, available under '
            'the Open '
            'Database License (ODbL).',
            key: const Key('openFoodFactsCredit'),
            style: context.steadyType.body,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: OutlineButton(
              key: const Key('openFoodFactsButton'),
              leading: const Icon(LucideIcons.externalLink),
              onPressed: _open,
              child: const Text('Open Food Facts'),
            ),
          ),
          if (_failed) ...[
            const SizedBox(height: 12),
            SelectableText(
              "Couldn't open the link. It's at $openFoodFactsUrl",
              key: const Key('openFoodFactsFallback'),
              style: context.steadyType.body,
            ),
          ],
        ],
      ),
    );
  }
}
