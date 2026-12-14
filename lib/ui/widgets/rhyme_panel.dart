import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/online.dart';
import '../../l10n/strings.dart';
import '../../theme.dart';

/// Wort-Suche (Reime, Synonyme …): Wort eingeben, Art aus [kinds] wählen, Ergebnisse nach Silben gruppiert.
/// Ein Tipp auf ein Wort ruft [onPick] auf (Standard: in die Zwischenablage kopieren).
class RhymePanel extends StatefulWidget {
  const RhymePanel({super.key, this.initialWord = '', this.onPick, this.kinds = rhymeKinds, this.german = false});

  /// Deutsche Wörter suchen (nur für den Hinweistext; die Suche selbst wählt [kinds]).
  final bool german;

  final String initialWord;
  final Map<String, String> kinds;
  final void Function(String word)? onPick;

  @override
  State<RhymePanel> createState() => _RhymePanelState();
}

class _RhymePanelState extends State<RhymePanel> {
  late final _word = TextEditingController(text: widget.initialWord);
  late String _kind = widget.kinds.keys.first;
  Future<List<FoundWord>>? _results;

  @override
  void initState() {
    super.initState();
    if (widget.initialWord.isNotEmpty) _search();
  }

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  void _search() {
    if (_word.text.trim().isEmpty) return;
    final results = searchWords(_word.text, _kind);
    results.ignore(); // Fehler zeigt der FutureBuilder; so gilt ein schneller Fehler (offline) nicht als unbehandelt
    setState(() {
      _results = results;
    });
  }

  void _pick(String word) {
    if (widget.onPick != null) return widget.onPick!(word);
    Clipboard.setData(ClipboardData(text: word));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('“$word” ${t('kopiert')}')));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _word,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        decoration: inputDecoration(
          t(widget.german ? 'Wort (Deutsch)' : 'Wort (Englisch)'),
          suffix: IconButton(tooltip: t('Suchen'), icon: const Icon(Icons.search), onPressed: _search),
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final MapEntry(:key, :value) in widget.kinds.entries)
            ChoiceChip(
              label: Text(t(value)),
              selected: _kind == key,
              onSelected: (_) {
                _kind = key;
                _search();
              },
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (_results != null)
        FutureBuilder(
          future: _results,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError) return Text(t('Keine Verbindung. Bist du online?'), style: metaStyle);
            final words = snap.data!;
            if (words.isEmpty) return Text(t('Nichts gefunden.'), style: metaStyle);
            final bySyllables = <int, List<String>>{};
            for (final w in words) {
              (bySyllables[w.syllables] ??= []).add(w.word);
            }
            final keys = bySyllables.keys.toList()..sort();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final k in keys) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      (k == 0 ? t('Weitere') : '$k ${t(k == 1 ? 'Silbe' : 'Silben')}').toUpperCase(),
                      style: labelStyle,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [for (final w in bySyllables[k]!) ActionChip(label: Text(w), onPressed: () => _pick(w))],
                  ),
                ],
              ],
            );
          },
        ),
    ],
  );
}
