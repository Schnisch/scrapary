import 'dart:convert';

import 'models.dart';

const backupFormat = 'scrapary-backup';
// Stored value from before the rename; such files must still restore.
const _oldBackupFormat = 'verso-backup';

String exportBackup(List<Poem> poems, List<SavedLine> lines, {DateTime? now}) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': backupFormat,
      'version': 1,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'poems': [for (final p in poems) p.toJson()],
      'lines': [for (final l in lines) l.toJson()],
    });

/// Wirft [FormatException], wenn es keine gültige Scrapary-Sicherung ist.
({List<Poem> poems, List<SavedLine> lines}) parseBackup(String text) {
  final Object? data;
  try {
    data = jsonDecode(text);
  } on FormatException {
    throw const FormatException('Keine gültige Sicherungsdatei.');
  }
  if (data is! Map<String, dynamic> || (data['format'] != backupFormat && data['format'] != _oldBackupFormat)) {
    throw const FormatException('Keine Scrapary-Sicherung.');
  }
  try {
    return (
      poems: [for (final p in data['poems'] as List? ?? const []) Poem.fromJson(p as Map<String, dynamic>)],
      lines: [for (final l in data['lines'] as List? ?? const []) SavedLine.fromJson(l as Map<String, dynamic>)],
    );
  } on TypeError {
    throw const FormatException('Die Sicherungsdatei ist beschädigt.');
  }
}
