import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/online.dart';
import '../../data/syllables.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../widgets/cards.dart';
import '../widgets/rhyme_panel.dart';
import '../widgets/saved_lines_panel.dart';

/// Liste der eigenen Gedichte.
class WriteTab extends StatelessWidget {
  const WriteTab(this.state, {super.key});

  final AppState state;

  void _open(BuildContext context, Poem p) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PoemEditor(state, p)));

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _open(context, Poem()),
      icon: const Icon(Icons.edit),
      label: Text(t('Neues Gedicht')),
    ),
    body: state.poems.isEmpty
        ? Center(
            child: EmptyState(icon: Icons.edit_note, text: t('Noch keine Gedichte. Fang einfach an.')),
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
            children: [
              for (final p in state.poems)
                AppCard(
                  onTap: () => _open(context, p),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title.isEmpty ? t('Ohne Titel') : p.title, style: cardTitleStyle),
                      if (p.body.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          p.body.trim().split('\n').take(2).join('\n'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: verseStyle.copyWith(fontSize: 15, color: muted),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(formatDate(p.updated).toUpperCase(), style: labelStyle),
                    ],
                  ),
                ),
            ],
          ),
  );
}

const _gutterWidth = 32.0;
const _bodyPadding = 12.0;

/// Silbenzahl rechts neben jeder Zeile. Misst, wie hoch jede Zeile umgebrochen wird,
/// damit die Zahl auf Höhe ihrer Zeile bleibt.
class _SyllableGutter extends StatelessWidget {
  const _SyllableGutter(this.text, this.textWidth, {required this.german});

  final bool german;

  final String text;
  final double textWidth;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Gleicher Stil wie im Textfeld: es legt den Theme-Stil (u. a. Buchstabenabstand) unter verseStyle.
    final style = Theme.of(context).textTheme.bodyLarge!.merge(verseStyle);
    // Das Textfeld hält rechts Platz für den Cursor frei (Breite 2 + Abstand 1).
    final width = (textWidth - 3).clamp(1.0, double.infinity);
    double heightOf(String line) {
      final painter = TextPainter(
        text: TextSpan(text: line.isEmpty ? ' ' : line, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final h = painter.height;
      painter.dispose();
      return h;
    }

    final lineHeight = heightOf(' ');
    return Padding(
      padding: const EdgeInsets.only(top: _bodyPadding),
      child: SizedBox(
        width: _gutterWidth,
        child: Column(
          children: [
            for (final line in text.split('\n'))
              SizedBox(
                height: heightOf(line),
                child: Align(
                  alignment: Alignment.topRight,
                  child: SizedBox(
                    height: lineHeight,
                    child: Center(
                      child: switch (lineSyllables(line, german: german)) {
                        0 => null,
                        final n => Text(
                          '$n',
                          semanticsLabel: '$n ${t(n == 1 ? 'Silbe' : 'Silben')}',
                          style: syllableCountStyle,
                        ),
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gedicht schreiben. Speichert beim Verlassen; Reim-Hilfe fügt Wörter an der Cursorposition ein.
class PoemEditor extends StatefulWidget {
  const PoemEditor(this.state, this.poem, {super.key});

  final AppState state;
  final Poem poem;

  @override
  State<PoemEditor> createState() => _PoemEditorState();
}

class _PoemEditorState extends State<PoemEditor> {
  late final _title = TextEditingController(text: widget.poem.title);
  late final _body = TextEditingController(text: widget.poem.body);
  // Entwurf sichern, sobald die App in den Hintergrund geht (sie könnte dort beendet werden).
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _save);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = widget.poem;
    if (p.title == _title.text && p.body == _body.text) return;
    if (p.id == null && _title.text.trim().isEmpty && _body.text.trim().isEmpty) return;
    p
      ..title = _title.text
      ..body = _body.text;
    await widget.state.savePoem(p);
  }

  /// Letztes Wort vor dem Cursor, als Vorschlag für die Reimsuche.
  String _wordBeforeCursor() {
    final end = _body.selection.isValid ? _body.selection.baseOffset : _body.text.length;
    final match = RegExp(r"([A-Za-zÀ-ÿ']+)\W*$").firstMatch(_body.text.substring(0, end));
    return match?.group(1) ?? '';
  }

  void _insert(String word) {
    final sel = _body.selection.isValid ? _body.selection : TextSelection.collapsed(offset: _body.text.length);
    final text = _body.text;
    final before = text.substring(0, sel.start);
    final insert = before.isEmpty || before.endsWith(' ') || before.endsWith('\n') ? word : ' $word';
    _body.value = TextEditingValue(
      text: text.replaceRange(sel.start, sel.end, insert),
      selection: TextSelection.collapsed(offset: sel.start + insert.length),
    );
    Navigator.pop(context);
  }

  void _rhymes() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: background,
    builder: (sheet) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(sheet).bottom),
      child: SingleChildScrollView(
        child: RhymePanel(
          initialWord: _wordBeforeCursor(),
          onPick: _insert,
          kinds: wordKindsFor(widget.state.writingLang),
          german: widget.state.writingLang == 'de',
        ),
      ),
    ),
  );

  /// Zitat als eigene Zeile(n) an der Cursorposition einfügen.
  void _insertLine(String text) {
    final sel = _body.selection.isValid ? _body.selection : TextSelection.collapsed(offset: _body.text.length);
    final before = _body.text.substring(0, sel.start);
    final insert = before.isEmpty || before.endsWith('\n') ? text : '\n$text';
    _body.value = TextEditingValue(
      text: _body.text.replaceRange(sel.start, sel.end, insert),
      selection: TextSelection.collapsed(offset: sel.start + insert.length),
    );
    Navigator.pop(context);
  }

  void _savedLines() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 1,
      builder: (_, scroll) => SavedLinesPanel(lines: widget.state.lines, onInsert: _insertLine, scroll: scroll),
    ),
  );

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(t('Gedicht löschen?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('Abbrechen'))),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(t('Löschen'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await widget.state.deletePoem(widget.poem);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _save();
    },
    child: Scaffold(
      backgroundColor: surface, // weißes „Papier“ zum Schreiben
      appBar: AppBar(
        actions: [
          ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) => IconButton(
              tooltip: t(widget.state.showSyllables ? 'Silbenzahl ausblenden' : 'Silbenzahl anzeigen'),
              isSelected: widget.state.showSyllables,
              icon: const Icon(Icons.pin_outlined),
              selectedIcon: const Icon(Icons.pin, color: sage),
              onPressed: widget.state.toggleSyllables,
            ),
          ),
          IconButton(tooltip: t('Gespeicherte Zeilen'), icon: const Icon(Icons.format_quote), onPressed: _savedLines),
          IconButton(tooltip: t('Reime finden'), icon: const Icon(Icons.music_note_outlined), onPressed: _rhymes),
          if (widget.poem.id != null)
            IconButton(tooltip: t('Löschen'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          TextField(
            controller: _title,
            style: h1Style,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(border: InputBorder.none, hintText: t('Titel')),
          ),
          LayoutBuilder(
            builder: (context, box) {
              final textWidth = box.maxWidth - _gutterWidth;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: textWidth,
                    child: TextField(
                      controller: _body,
                      style: verseStyle,
                      maxLines: null,
                      minLines: 12,
                      autofocus: widget.poem.id == null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: _bodyPadding),
                        hintText: t('Deine Verse …'),
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: Listenable.merge([_body, widget.state]),
                    builder: (context, _) => widget.state.showSyllables
                        ? _SyllableGutter(_body.text, textWidth, german: widget.state.writingLang == 'de')
                        : const SizedBox(width: _gutterWidth),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
