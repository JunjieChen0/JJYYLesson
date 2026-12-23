import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../views/donate_page.dart';

/// Red heart at the top right of every page, leading to the tip page.
class DonateActionButton extends StatelessWidget {
  const DonateActionButton({super.key, this.compact = false});

  /// Narrower, for title bars that already hold several buttons.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.donateTitle,
      visualDensity: compact ? VisualDensity.compact : null,
      padding: compact ? const EdgeInsets.symmetric(horizontal: 5) : null,
      constraints: compact
          ? const BoxConstraints(minWidth: 34, minHeight: 36)
          : null,
      icon: const Icon(
        Icons.favorite_rounded,
        size: 21,
        color: Color(0xFFE5484D),
      ),
      onPressed: () => openDonatePage(context),
    );
  }
}
