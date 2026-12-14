import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/online.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../widgets/cards.dart';
import '../widgets/line_sheet.dart';

/// Gedichte und Songtexte im Internet suchen oder eigenen Text einfügen, dann Zeilen herauspicken.
class DiscoverTab extends StatefulWidget {
  const DiscoverTab(this.state, {super.key});

  final AppState state;

  @override
  State<DiscoverTab> createState() => _DiscoverTabState();
}

class _DiscoverTabState extends State<DiscoverTab> {
  String _mode = 'poems';
  final _query = TextEditingController();
  final _pasted = TextEditingController();
  final _pastedSource = TextEditingController();
  Future<List<FoundText>>? _results;

  @override
  void dispose() {
    for (final c in [_query, _pasted, _pastedSource]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _german => widget.state.writingLang == 'de';

  void _search() {
    if (_query.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final results = switch (_mode) {
      'poems' when _german => searchPoemsDe(_query.text),
      'poems' => searchPoems(_query.text),
      _ => searchLyrics(_query.text),
    };
    results.ignore(); // Fehler zeigt der FutureBuilder; so gilt ein schneller Fehler (offline) nicht als unbehandelt
    setState(() {
      _results = results;
    });
  }

  void _read(FoundText text) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReaderPage(widget.state, text)));

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
    children: [
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'poems', label: Text(t('Gedichte'))),
          ButtonSegment(value: 'lyrics', label: Text(t('Songtexte'))),
          ButtonSegment(value: 'paste', label: Text(t('Einfügen'))),
        ],
        selected: {_mode},
        onSelectionChanged: (s) => setState(() {
          _mode = s.first;
          _results = null;
        }),
      ),
      const SizedBox(height: 14),
      if (_mode == 'paste') ...[
        Text(t('Text von einer Webseite kopieren und hier einfügen.'), style: metaStyle),
        const SizedBox(height: 8),
        TextField(controller: _pastedSource, decoration: inputDecoration(t('Quelle (Titel – Autor)'))),
        const SizedBox(height: 8),
        TextField(
          controller: _pasted,
          maxLines: null,
          minLines: 8,
          style: verseStyle,
          decoration: inputDecoration(t('Text einfügen')),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            if (_pasted.text.trim().isEmpty) return;
            _read((title: _pastedSource.text.trim(), author: '', text: _pasted.text.trim()));
          },
          child: Text(t('Zeilen auswählen')),
        ),
      ] else ...[
        if (_mode == 'poems')
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              t(
                _german
                    ? 'Gemeinfreie deutsche Gedichte von Wikisource.'
                    : 'Klassische, gemeinfreie Gedichte von PoetryDB.',
              ),
              style: metaStyle,
            ),
          ),
        TextField(
          controller: _query,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: inputDecoration(
            t(
              _mode != 'poems'
                  ? 'Songtitel und/oder Künstler'
                  : _german
                  ? 'Titel, Dichter oder Stichwort'
                  : 'Titel oder Dichter (Englisch)',
            ),
            suffix: IconButton(tooltip: t('Suchen'), icon: const Icon(Icons.search), onPressed: _search),
          ),
        ),
        const SizedBox(height: 18),
        if (_results != null)
          FutureBuilder(
            future: _results,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) return Text(t('Keine Verbindung. Bist du online?'), style: metaStyle);
              if (snap.data!.isEmpty) return Text(t('Nichts gefunden.'), style: metaStyle);
              return Column(
                children: [
                  for (final r in snap.data!)
                    AppCard(
                      onTap: () => _read(r),
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.title, style: cardTitleStyle),
                                const SizedBox(height: 2),
                                Text(r.author, style: metaStyle),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: primary),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    ],
  );
}

/// Zeigt einen Text Zeile für Zeile; angetippte Zeilen werden markiert und zusammen gespeichert.
class ReaderPage extends StatefulWidget {
  const ReaderPage(this.state, this.text, {super.key});

  final AppState state;
  final FoundText text;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late final _lines = widget.text.text.split('\n');
  final _selected = <int>{};

  String get _source => [widget.text.title, widget.text.author].where((s) => s.isNotEmpty).join(' – ');

  Future<void> _saveSelection() async {
    final text = (_selected.toList()..sort()).map((i) => _lines[i].trim()).join('\n');
    final saved = await showLineSheet(context, widget.state, SavedLine(text: text, source: _source));
    if (saved == true && mounted) {
      setState(_selected.clear);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('In deiner Sammlung gespeichert.'))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: surface,
    appBar: AppBar(title: Text(widget.text.title, overflow: TextOverflow.ellipsis)),
    floatingActionButton: _selected.isEmpty
        ? null
        : FloatingActionButton.extended(
            onPressed: _saveSelection,
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text('${t('Speichern')} (${_selected.length})'),
          ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.text.author.isNotEmpty) Text(widget.text.author.toUpperCase(), style: labelStyle),
              const SizedBox(height: 4),
              Text(t('Tippe auf Zeilen, um sie auszuwählen.'), style: metaStyle),
            ],
          ),
        ),
        for (final (i, l) in _lines.indexed)
          if (l.trim().isEmpty)
            const SizedBox(height: 16)
          else
            Semantics(
              selected: _selected.contains(i),
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _selected.contains(i) ? _selected.remove(i) : _selected.add(i)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 48),
                  margin: const EdgeInsets.symmetric(vertical: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _selected.contains(i) ? selectedTint : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(l.trim(), style: verseStyle)),
                      if (_selected.contains(i)) const Icon(Icons.check_circle, color: primary, size: 20),
                    ],
                  ),
                ),
              ),
            ),
      ],
    ),
  );
}
