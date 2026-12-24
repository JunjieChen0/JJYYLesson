import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../utils/background_legibility.dart';

/// Opacity slider that only takes effect on confirm: applying redraws every
/// page, which is too heavy to do on each step of a drag.
class BackgroundOpacitySlider extends StatefulWidget {
  const BackgroundOpacitySlider({
    super.key,
    required this.value,
    required this.onConfirm,
  });

  final double value;
  final ValueChanged<double> onConfirm;

  @override
  State<BackgroundOpacitySlider> createState() =>
      _BackgroundOpacitySliderState();
}

class _BackgroundOpacitySliderState extends State<BackgroundOpacitySlider> {
  late double _draft = widget.value;

  @override
  void didUpdateWidget(BackgroundOpacitySlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _draft = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      title: Text(l10n.settingsBackgroundOpacity((_draft * 100).round())),
      subtitle: Slider(
        value: _draft,
        min: 0.05,
        max: maxBackgroundOpacity,
        onChanged: (v) => setState(() => _draft = v),
      ),
      trailing: FilledButton(
        onPressed:
            _draft == widget.value ? null : () => widget.onConfirm(_draft),
        child: Text(l10n.settingsBackgroundApply),
      ),
    );
  }
}
