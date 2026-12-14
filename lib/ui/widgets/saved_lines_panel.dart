import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../l10n/strings.dart';
import '../../theme.dart';

/// Gespeicherte Zeilen beim Schreiben durchsehen: Suche über Text, Quelle, Kommentar und Tags.
/// [onInsert] fügt eine Zeile ins Gedicht ein.
class SavedLinesPanel extends StatefulWidget {
  const SavedLinesPanel({super.key, required this.lines, required this.onInsert, required this.scroll});

  final List<SavedLine> lines;
  final void Function(String text) onInsert;
  final ScrollController scroll;

  @override
  State<SavedLinesPanel> createState() => _SavedLinesPanelState();
}

class _SavedLinesPanelState extends State<SavedLinesPanel> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.lines.where((l) => l.matches(_query.text)).toList();
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(t('Gespeicherte Zeilen'), style: h1Style),
        const SizedBox(height: 12),
        TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          decoration: inputDecoration(t('Suchen – Text, Kommentar oder Tag'), suffix: const Icon(Icons.search)),
        ),
        const SizedBox(height: 16),
        if (widget.lines.isEmpty)
          Text(t('Noch keine Lieblingszeilen. Unter „Entdecken“ findest du Gedichte und Songtexte.'), style: metaStyle)
        else if (shown.isEmpty)
          Text(t('Nichts gefunden.'), style: metaStyle),
        for (final l in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DecoratedBox(
              decoration: cardDecoration,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 4, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.text, style: quoteStyle),
                          if (l.source.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(l.source.toUpperCase(), style: labelStyle),
                          ],
                          if (l.comment.isNotEmpty) ...[const SizedBox(height: 8), Text(l.comment, style: metaStyle)],
                          if (l.tags.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(l.tags.join(' · '), style: metaStyle.copyWith(color: sage)),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: t('Ins Gedicht einfügen'),
                      icon: const Icon(Icons.playlist_add, color: primary),
                      onPressed: () => widget.onInsert(l.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
