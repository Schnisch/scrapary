import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../widgets/cards.dart';
import '../widgets/line_sheet.dart';

/// Sammlung der Lieblingszeilen mit Suche und Tag-Filter.
class LinesTab extends StatefulWidget {
  const LinesTab(this.state, {super.key});

  final AppState state;

  @override
  State<LinesTab> createState() => _LinesTabState();
}

class _LinesTabState extends State<LinesTab> {
  final _query = TextEditingController();
  String? _tag; // gewählter Tag-Filter, zusätzlich zur Textsuche

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) => setState(() => _tag = _tag == tag ? null : tag);

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final shown = state.lines.where((l) => (_tag == null || l.tags.contains(_tag)) && l.matches(_query.text)).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: t('Zeile hinzufügen'),
        onPressed: () => showLineSheet(context, state, SavedLine()),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
        children: [
          TextField(
            controller: _query,
            onChanged: (_) => setState(() {}),
            decoration: inputDecoration(
              t('Suchen – Text, Kommentar oder Tag'),
              suffix: _query.text.isEmpty
                  ? const Icon(Icons.search)
                  : IconButton(
                      tooltip: t('Leeren'),
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_query.clear),
                    ),
            ),
          ),
          if (state.allTags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in state.allTags)
                  FilterChip(
                    label: Text(tag),
                    selected: _tag == tag,
                    backgroundColor: tagBackground,
                    labelStyle: TextStyle(color: _tag == tag ? onHeader : ink, fontWeight: FontWeight.w600),
                    onSelected: (_) => _toggleTag(tag),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          if (state.lines.isEmpty)
            EmptyState(
              icon: Icons.format_quote,
              text: t('Noch keine Lieblingszeilen. Unter „Entdecken“ findest du Gedichte und Songtexte.'),
            )
          else if (shown.isEmpty)
            EmptyState(icon: Icons.search_off, text: t('Nichts gefunden.')),
          for (final l in shown)
            AppCard(
              onTap: () => showLineSheet(context, state, l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.text, style: quoteStyle),
                  if (l.source.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(l.source.toUpperCase(), style: labelStyle),
                  ],
                  if (l.comment.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: lavenderSoft,
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                      child: Text(l.comment, style: const TextStyle(color: ink, height: 1.4)),
                    ),
                  ],
                  if (l.tags.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in l.tags)
                          ActionChip(
                            label: Text(tag),
                            backgroundColor: tagBackground,
                            onPressed: () => _toggleTag(tag),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
