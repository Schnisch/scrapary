import 'dart:io';

import 'package:sqflite/sqflite.dart';

/// Versteckter Ordner im gemeinsamen Speicher: übersteht eine Deinstallation, braucht ab Android 11 keine Berechtigung.
// shortcut: fester Pfad für Benutzer 0, ohne Speicher-Berechtigung auf Android < 11; dort und bei Fehlern
// wird in den privaten App-Ordner gesichert. Bei Bedarf auf MediaStore/SAF umstellen.
const publicBackupDir = '/storage/emulated/0/Documents/.scrapary';
const keepBackups = 14;

/// Schreibt die Sicherung von heute (ersetzt eine frühere von heute) und behält die neuesten [keepBackups].
/// Probiert die Ordner der Reihe nach; liefert den genutzten Ordner.
Future<String> writeAutoBackup(String json, {DateTime? now, List<String>? dirs}) async {
  final d = now ?? DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final name = 'scrapary-${d.year}-${two(d.month)}-${two(d.day)}.json';
  Object? lastError;
  for (final path in dirs ?? [publicBackupDir, '${await getDatabasesPath()}/backups']) {
    try {
      final dir = await Directory(path).create(recursive: true);
      // Erst vollständig schreiben, dann umbenennen: ein Abbruch zerstört nie die bisherige Sicherung.
      final tmp = await File('${dir.path}/$name.tmp').writeAsString(json, flush: true);
      await tmp.rename('${dir.path}/$name');
      await _prune(dir);
      return dir.path;
    } catch (e) {
      lastError = e;
    }
  }
  throw FileSystemException('Automatische Sicherung fehlgeschlagen: $lastError');
}

Future<void> _prune(Directory dir) async {
  final files = [
    for (final f in await dir.list().toList())
      if (f is File && RegExp(r'scrapary-\d{4}-\d{2}-\d{2}\.json$').hasMatch(f.path)) f,
  ]..sort((a, b) => b.path.compareTo(a.path)); // Datum im Namen: neueste zuerst
  for (final old in files.skip(keepBackups)) {
    try {
      await old.delete();
    } catch (_) {
      // z. B. Datei einer früheren Installation, die wir nicht löschen dürfen
    }
  }
}
