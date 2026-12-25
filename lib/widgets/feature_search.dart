import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../repositories/feature_search_repository.dart';
import 'liquid_glass.dart';

/// One feature that can be found by name or by the words people use for it.
class FeatureSearchEntry {
  const FeatureSearchEntry({
    required this.icon,
    required this.title,
    required this.location,
    required this.keywords,
    required this.onTap,
  });

  final IconData icon;
  final String title;

  /// Where the feature normally lives, shown under the title.
  final String location;

  /// Other words for it, in both languages; never shown.
  final String keywords;
  final VoidCallback onTap;

  /// Whether every space-separated word of [query] occurs in this entry.
  bool matches(String query) {
    final text = '$title $keywords'.toLowerCase();
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((word) => text.contains(word));
  }
}

/// A search box above [child]; while there is a query, matching [entries]
/// take the place of [child].
class FeatureSearch extends StatefulWidget {
  const FeatureSearch({
    super.key,
    required this.entries,
    required this.liquidGlass,
    this.onStart,
    required this.child,
  });

  final List<FeatureSearchEntry> entries;
  final bool liquidGlass;

  /// Called when the search box is entered.
  final VoidCallback? onStart;
  final Widget child;

  @override
  State<FeatureSearch> createState() => _FeatureSearchState();
}

class _FeatureSearchState extends State<FeatureSearch> {
  static const _repository = FeatureSearchRepository();

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  Future<void> _onFocusChange() async {
    setState(() {});
    if (!_focus.hasFocus) return;
    widget.onStart?.call();
    final history = await _repository.loadHistory();
    if (mounted) setState(() => _history = history);
  }

  Future<void> _clearHistory() async {
    setState(() => _history = const []);
    await _repository.clearHistory();
  }

  void _searchAgain(String query) {
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    setState(() {});
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('feature_search_field'),
          controller: _controller,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: context.l10n.featureSearchHint,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: context.l10n.featureSearchClear,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_controller.clear),
                  ),
            filled: true,
            isDense: true,
            fillColor: scheme.surfaceContainerLowest,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: scheme.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: scheme.primary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (query.isNotEmpty)
          _buildResults(context, query)
        else if (_focus.hasFocus && _history.isNotEmpty)
          _buildHistory(context),
        // Kept alive so that searching does not reload the balance card.
        Offstage(offstage: query.isNotEmpty, child: widget.child),
      ],
    );
  }

  Widget _buildHistory(BuildContext context) {
    final l10n = context.l10n;
    // Part of the search box: a tap in here must not leave it.
    return TextFieldTapRegion(
      child: Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.featureSearchRecent,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                TextButton(
                  key: const ValueKey('feature_search_clear_recent'),
                  onPressed: _clearHistory,
                  child: Text(l10n.featureSearchClearRecent),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final query in _history)
                  ActionChip(
                    label: Text(query),
                    onPressed: () => _searchAgain(query),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context, String query) {
    final matches = [
      for (final entry in widget.entries)
        if (entry.matches(query)) entry,
    ];
    bool isNamed(FeatureSearchEntry entry) =>
        entry.title.toLowerCase().contains(query.toLowerCase());
    // Those named like it come before those that only have to do with it.
    final results = [
      ...matches.where(isNamed),
      ...matches.where((entry) => !isNamed(entry)),
    ];
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          context.l10n.featureSearchEmpty,
          textAlign: TextAlign.center,
        ),
      );
    }
    return LiquidGlassCard(
      enabled: widget.liquidGlass,
      child: Column(
        children: [
          for (final entry in results)
            ListTile(
              leading: Icon(entry.icon),
              title: Text(entry.title),
              subtitle: Text(entry.location),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                unawaited(_repository.remember(query));
                entry.onTap();
              },
            ),
        ],
      ),
    );
  }
}
