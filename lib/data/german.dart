import 'dart:math';

import 'package:flutter/services.dart';

/// Gebündelte deutsche Daten (Herkunft und Lizenzen: assets/de/README.md).
/// Bis [loadGermanData] fertig ist, zählt [countSyllablesDe] nur Vokalgruppen und Reime gibt es keine.
Hyphenator? germanHyphenator;

/// Die häufigsten deutschen Wörter, kleingeschrieben, häufigstes zuerst.
List<String> germanWords = const [];
Map<String, int> _rank = const {};

Future<void>? _loading;

Future<void> loadGermanData() => _loading ??= () async {
  try {
    final [patterns, words] = await Future.wait([
      rootBundle.loadString('assets/de/hyphenation.txt'),
      rootBundle.loadString('assets/de/words.txt'),
    ]);
    setGermanData(patterns, words);
  } catch (_) {
    _loading = null; // beim nächsten Mal neu versuchen
    rethrow;
  }
}();

/// Für Tests: Daten direkt setzen.
void setGermanData(String patterns, String words) {
  germanHyphenator = Hyphenator(patterns);
  germanWords = words.split('\n').map((w) => w.trim()).where((w) => w.isNotEmpty).toList();
  _rank = {for (final (i, w) in germanWords.indexed) w: i};
  _rhymeKeys = null;
}

/// Häufigkeitsrang eines Worts (0 = häufigstes); unbekannte Wörter ganz hinten.
int germanRank(String word) => _rank[word.toLowerCase()] ?? 1 << 30;

/// Silbentrennung nach Liang (dasselbe Verfahren wie TeX und Textverarbeitungen).
class Hyphenator {
  Hyphenator(String patterns) {
    for (final p in patterns.split(RegExp(r'\s+'))) {
      if (p.isEmpty) continue;
      final letters = p.replaceAll(RegExp('[0-9]'), '');
      final values = List.filled(letters.length + 1, 0);
      var i = 0;
      for (final c in p.split('')) {
        if (int.tryParse(c) case final v?) {
          values[i] = v;
        } else {
          i++;
        }
      }
      _patterns[letters] = values;
      _maxLength = max(_maxLength, letters.length);
    }
  }

  final _patterns = <String, List<int>>{};
  var _maxLength = 0;

  /// Teile eines Worts an allen möglichen Trennstellen, z. B. „Fa-mi-li-e“.
  List<String> parts(String word) {
    final w = '.${word.toLowerCase()}.';
    final points = List.filled(w.length + 1, 0);
    for (var i = 0; i < w.length; i++) {
      for (var j = i + 1; j <= min(w.length, i + _maxLength); j++) {
        final values = _patterns[w.substring(i, j)];
        if (values == null) continue;
        for (var k = 0; k < values.length; k++) {
          points[i + k] = max(points[i + k], values[k]);
        }
      }
    }
    final result = <String>[];
    var start = 0;
    // Wie TeX: mindestens zwei Buchstaben vor der ersten und nach der letzten Trennstelle.
    for (var c = 2; c <= word.length - 2; c++) {
      if (points[c + 1].isOdd) {
        result.add(word.substring(start, c));
        start = c;
      }
    }
    return result..add(word.substring(start));
  }
}

// Doppellaute und lange Vokale: ein Silbenkern.
const _nuclei = ['äu', 'ie', 'ei', 'ai', 'au', 'eu', 'ey', 'ay', 'aa', 'ee', 'oo'];
final _vowels = RegExp('[aeiouyäöü]+');

/// Silbenkerne in [w] mit ihrer Position, z. B. „liebe“ → [(1, ie), (4, e)].
List<(int, String)> vowelNuclei(String w) {
  final result = <(int, String)>[];
  for (final m in _vowels.allMatches(w)) {
    var at = m.start;
    while (at < m.end) {
      final run = w.substring(at, m.end);
      final n = _nuclei.firstWhere(run.startsWith, orElse: () => run[0]);
      result.add((at, n));
      at += n.length;
    }
  }
  return result;
}

/// Schreibweisen, die gleich klingen, angleichen: März/Herz, Häuser/Kreuzer, Stadt/satt.
String _soundSpelling(String word) => word
    .toLowerCase()
    .replaceAll('äu', 'eu')
    .replaceAll('ä', 'e')
    .replaceAll(RegExp('a[iy]|ey'), 'ei')
    .replaceAll('ß', 'ss')
    .replaceAll('tz', 'z')
    .replaceAll('dt', 't')
    .replaceAll('ck', 'k')
    .replaceAll('ph', 'f')
    .replaceAll('th', 't')
    .replaceAll(RegExp(r'd$'), 't');

// Unbetonte Endsilbe mit e: -e, -en, -er, -el, -em, -es, -et, -ern, -eln, -est, -end …
final _schwaTail = RegExp(r'^e(n|r|l|m|s|t|rn|ln|st|nd|ns|rs|ls)?$');

/// Reimschlüssel: alles ab dem betonten Vokal, z. B. Herz → „erz“, Liebe → „iebe“, gedacht → „acht“.
///
/// shortcut: nimmt die letzte Silbe ohne Schwa-e als betont; bei Fremdwörtern (Natur, Musik) oft richtig,
/// bei Wörtern mit betonter Vorsilbe (Antwort) nicht. Besser wäre ein Aussprachewörterbuch.
String rhymeKey(String word) {
  final w = _soundSpelling(word);
  final nuclei = vowelNuclei(w);
  if (nuclei.isEmpty) return w;
  var (at, _) = nuclei.last;
  if (nuclei.length > 1 && _schwaTail.hasMatch(w.substring(at))) at = nuclei[nuclei.length - 2].$1;
  return w.substring(at);
}

/// Schlüssel für Fast-Reime: dieselben Vokale ab der Betonung und derselbe letzte Laut,
/// z. B. Nacht → „a·t“ (satt, Kraft, alt), Liebe → „ie·e·“ (Wiese, Tiefe). [key] ist ein [rhymeKey].
String nearRhymeKey(String key) {
  final last = key.isEmpty || _vowels.hasMatch(key[key.length - 1]) ? '' : key[key.length - 1];
  return '${vowelNuclei(key).map((n) => n.$2).join('·')}·$last';
}

List<String>? _rhymeKeys; // pro Wort in [germanWords], beim ersten Reim berechnet

/// Reime aus der gebündelten Wortliste, häufigste zuerst, ohne das Wort selbst.
/// Fast-Reime: die ähnlichsten zuerst (gleicher Anfang und gleiches Ende des Reimteils: Herzen → werden vor gehen).
List<String> germanRhymes(String word, {bool near = false, int limit = 120}) {
  final keys = _rhymeKeys ??= germanWords.map(rhymeKey).toList();
  final q = word.toLowerCase();
  final exact = rhymeKey(q);
  if (!near) {
    return [
      for (final (i, w) in germanWords.indexed)
        if (w != q && keys[i] == exact) w,
    ].take(limit).toList();
  }
  final nearKey = nearRhymeKey(exact);
  final found = [
    for (final (i, w) in germanWords.indexed)
      if (keys[i] != exact && nearRhymeKey(keys[i]) == nearKey) (w, _overlap(keys[i], exact)),
  ];
  // List.sort ist nicht stabil; die Wortliste ist schon nach Häufigkeit sortiert, daher Rang als zweiter Schlüssel.
  final rank = {for (final (i, (w, _)) in found.indexed) w: i};
  found.sort((a, b) => a.$2 != b.$2 ? b.$2.compareTo(a.$2) : rank[a.$1]!.compareTo(rank[b.$1]!));
  return [for (final (w, _) in found.take(limit)) w];
}

/// Gleiche Buchstaben am Anfang plus am Ende zweier Reimteile.
int _overlap(String a, String b) {
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  var end = 0;
  while (end < a.length - start && end < b.length - start && a[a.length - 1 - end] == b[b.length - 1 - end]) {
    end++;
  }
  return start + end;
}
