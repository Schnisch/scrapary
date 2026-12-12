import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../l10n/strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';

/// Lieblingszeile anlegen oder bearbeiten (Text, Quelle, Kommentar, Tags). Liefert true nach dem Speichern.
Future<bool?> showLineSheet(BuildContext context, AppState state, SavedLine line) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: background,
  builder: (_) => _LineSheet(state, line),
);

class _LineSheet extends StatefulWidget {
  const _LineSheet(this.state, this.line);

  final AppState state;
  final SavedLine line;

  @override
  State<_LineSheet> createState() => _LineSheetState();
}

class _LineSheetState extends State<_LineSheet> {
  late final _text = TextEditingController(text: widget.line.text);
  late final _source = TextEditingController(text: widget.line.source);
  late final _comment = TextEditingController(text: widget.line.comment);
  late final _tags = TextEditingController(text: widget.line.tags.join(', '));

  @override
  void dispose() {
    for (final c in [_text, _source, _comment, _tags]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_text.text.trim().isEmpty) return;
    final l = widget.line
      ..text = _text.text.trim()
      ..source = _source.text.trim()
      ..comment = _comment.text.trim()
      ..tags = parseTags(_tags.text);
    await widget.state.saveLine(l);
    if (mounted) Navigator.pop(context, true);
  }

  void _addTag(String tag) {
    final tags = parseTags(_tags.text);
    if (!tags.contains(tag)) setState(() => _tags.text = [...tags, tag].join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final known = widget.state.allTags.take(12);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(t(widget.line.id == null ? 'Zeile speichern' : 'Zeile bearbeiten'), style: h1Style),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              maxLines: null,
              minLines: 2,
              style: quoteStyle,
              decoration: inputDecoration(t('Die Zeile(n)')),
            ),
            const SizedBox(height: 10),
            TextField(controller: _source, decoration: inputDecoration(t('Quelle (Titel – Autor)'))),
            const SizedBox(height: 10),
            TextField(
              controller: _comment,
              maxLines: null,
              minLines: 2,
              decoration: inputDecoration(t('Dein Kommentar: Was berührt dich daran?')),
            ),
            const SizedBox(height: 10),
            TextField(controller: _tags, decoration: inputDecoration(t('Tags, mit Komma getrennt'))),
            if (known.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final tag in known)
                    ActionChip(label: Text(tag), backgroundColor: tagBackground, onPressed: () => _addTag(tag)),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.line.id != null)
                  TextButton.icon(
                    onPressed: () async {
                      await widget.state.deleteLine(widget.line);
                      if (context.mounted) Navigator.pop(context, true);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: Text(t('Löschen')),
                  ),
                const Spacer(),
                FilledButton(onPressed: _save, child: Text(t('Speichern'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
