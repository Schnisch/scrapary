import 'package:flutter/foundation.dart';

import '../data/backup.dart';
import '../data/german.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/auto_backup.dart';

/// Einzige Quelle der Wahrheit; jede Änderung und jedes Speichern läuft hierüber.
class AppState extends ChangeNotifier {
  AppState(this._store, {this.backupWriter = writeAutoBackup});

  final Store _store;

  /// Schreibt eine automatische Sicherung; in Tests ersetzbar.
  final Future<String> Function(String json) backupWriter;
  List<Poem> poems = [];
  List<SavedLine> lines = [];
  bool loaded = false;

  /// Silbenzahl im Editor anzeigen (wird gespeichert).
  bool showSyllables = true;

  /// Sprache der Gedichte ('en' oder 'de'): bestimmt Reime, Synonyme und Silbenzählung. Die Oberfläche bleibt englisch.
  String writingLang = 'en';

  /// Fehlermeldung für den Banner; [retry] wiederholt die fehlgeschlagene Aktion.
  String? error;
  Future<void> Function()? retry;

  Future<void> load() => _run(() async {
    poems = await _store.loadPoems();
    lines = await _store.loadLines();
    showSyllables = await _store.loadSetting('showSyllables') != 'false';
    writingLang = await _store.loadSetting('writingLang') == 'de' ? 'de' : 'en';
    loaded = true;
    _loadGerman();
  });

  /// Automatische Sicherung (beim Start und wenn die App in den Hintergrund geht).
  /// Leere Daten werden nie gesichert, damit nach einer Neuinstallation keine gute Sicherung ersetzt wird.
  Future<void> autoBackup() async {
    if (!loaded || (poems.isEmpty && lines.isEmpty)) return;
    try {
      await backupWriter(exportBackup(poems, lines));
    } catch (_) {
      // Kein Banner: die manuelle Sicherung im Menü bleibt; die nächste automatische versucht es erneut.
    }
  }

  Future<void> toggleSyllables() {
    showSyllables = !showSyllables;
    notifyListeners(); // sofort umschalten, auch wenn das Speichern noch läuft
    return _run(() => _store.saveSetting('showSyllables', '$showSyllables'));
  }

  Future<void> setWritingLang(String lang) {
    writingLang = lang;
    notifyListeners();
    _loadGerman();
    return _run(() => _store.saveSetting('writingLang', lang));
  }

  // Wortliste und Silbentrennung nur laden, wenn deutsch geschrieben wird; danach Silbenzahlen neu zeichnen.
  // Fehler hier sind egal: die Reimsuche lädt selbst noch einmal und zeigt dann ihren Fehler.
  void _loadGerman() {
    if (writingLang == 'de') loadGermanData().then((_) => notifyListeners(), onError: (_) {});
  }

  /// Alle Tags, häufigste zuerst.
  List<String> get allTags {
    final counts = <String, int>{};
    for (final l in lines) {
      for (final t in l.tags) {
        counts[t] = (counts[t] ?? 0) + 1;
      }
    }
    return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  }

  Future<void> savePoem(Poem p) => _run(() async {
    p.updated = DateTime.now();
    p.id = await _store.savePoem(p);
    poems = [p, ...poems.where((x) => x.id != p.id)];
  });

  Future<void> deletePoem(Poem p) => _run(() async {
    if (p.id != null) await _store.deletePoem(p.id!);
    poems = poems.where((x) => x != p).toList();
  });

  Future<void> saveLine(SavedLine l) => _run(() async {
    l.id = await _store.saveLine(l);
    lines = [l, ...lines.where((x) => x.id != l.id)];
  });

  Future<void> deleteLine(SavedLine l) => _run(() async {
    if (l.id != null) await _store.deleteLine(l.id!);
    lines = lines.where((x) => x != l).toList();
  });

  /// Wirft bei Fehler weiter, damit die Oberfläche „unverändert“ melden kann.
  Future<void> restore(List<Poem> newPoems, List<SavedLine> newLines) async {
    await _store.replaceAll(newPoems, newLines);
    await load();
  }

  void clearError() {
    error = null;
    retry = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      error = null;
      retry = null;
    } catch (_) {
      // Eingaben bleiben im Speicher erhalten; Banner bietet „Erneut versuchen“.
      error = 'Speichern fehlgeschlagen. Ist der Gerätespeicher voll?';
      retry = () => _run(action);
    }
    notifyListeners();
  }
}
