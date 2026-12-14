import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrapary/data/backup.dart';
import 'package:scrapary/data/models.dart';
import 'package:scrapary/data/online.dart';
import 'package:scrapary/data/store.dart';
import 'package:scrapary/l10n/strings.dart';
import 'package:scrapary/state/app_state.dart';

class FakeStore implements Store {
  final poems = <int, Poem>{};
  final lines = <int, SavedLine>{};
  final settings = <String, String>{};
  bool fail = false;
  int _next = 1;

  Future<void> _check() async {
    if (fail) throw StateError('disk full');
  }

  @override
  Future<List<Poem>> loadPoems() async => poems.values.toList();
  @override
  Future<int> savePoem(Poem p) async {
    await _check();
    final id = p.id ?? _next++;
    poems[id] = p;
    return id;
  }

  @override
  Future<String?> loadSetting(String key) async => settings[key];
  @override
  Future<void> saveSetting(String key, String value) async {
    await _check();
    settings[key] = value;
  }

  @override
  Future<void> deletePoem(int id) async => poems.remove(id);
  @override
  Future<List<SavedLine>> loadLines() async => lines.values.toList();
  @override
  Future<int> saveLine(SavedLine l) async {
    await _check();
    final id = l.id ?? _next++;
    lines[id] = l;
    return id;
  }

  @override
  Future<void> deleteLine(int id) async => lines.remove(id);
  @override
  Future<void> replaceAll(List<Poem> p, List<SavedLine> l) async {
    await _check();
    poems
      ..clear()
      ..addAll({for (final x in p) x.id!: x});
    lines
      ..clear()
      ..addAll({for (final x in l) x.id!: x});
  }
}

void main() {
  test('parseTags normalises', () {
    expect(parseTags('Liebe, #Herbst ,liebe  meer'), ['liebe', 'herbst', 'meer']);
    expect(parseTags(' , # '), isEmpty);
  });

  test('line search by text, source and tag', () {
    final l = SavedLine(text: 'The fog comes on little cat feet', source: 'Sandburg', tags: ['nebel', 'katze']);
    expect(l.matches('CAT'), isTrue);
    expect(l.matches('sandburg'), isTrue);
    expect(l.matches('katze'), isTrue);
    expect(l.matches('nothing'), isFalse);
    expect(l.matches(''), isTrue);
  });

  test('backup round trip and rejects foreign files', () {
    final text = exportBackup(
      [Poem(id: 1, title: 'A', body: 'b')],
      [
        SavedLine(id: 2, text: 'x', tags: ['t']),
      ],
    );
    final b = parseBackup(text);
    expect(b.poems.single.title, 'A');
    expect(b.lines.single.tags, ['t']);
    expect(() => parseBackup('nope'), throwsFormatException);
    expect(() => parseBackup('{"format":"other"}'), throwsFormatException);
    expect(() => parseBackup('{"format":"scrapary-backup","poems":[1]}'), throwsFormatException);
    expect(parseBackup('{"format":"verso-backup","poems":[{"title":"Alt"}]}').poems.single.title, 'Alt');
  });

  test('API parsers', () {
    expect(parsePoems({'status': 404}), isEmpty);
    expect(
      parsePoems([
        {
          'title': 'T',
          'author': 'A',
          'lines': ['a', 'b'],
        },
      ]).single.text,
      'a\nb',
    );
    expect(
      parseLyrics([
        {'trackName': 'S', 'artistName': 'X', 'plainLyrics': null},
        {'trackName': 'S2', 'artistName': 'X', 'plainLyrics': ' la \n'},
      ]).single.text,
      'la',
    );
    expect(
      parseWords([
        {'word': 'art', 'numSyllables': 1},
        {'score': 3},
      ]),
      [(word: 'art', syllables: 1)],
    );
    // Synonyme: nur echte, nicht zu seltene Einzelwörter
    expect(
      parseWords([
        {
          'word': 'glad',
          'numSyllables': 1,
          'tags': ['adj', 'f:21.4'],
        },
        {
          'word': 'halcyon',
          'numSyllables': 3,
          'tags': ['adj', 'f:0.29'],
        },
        {
          'word': 'riant',
          'numSyllables': 2,
          'tags': ['adj', 'f:0.038'],
        },
        {
          'word': 'black market',
          'numSyllables': 3,
          'tags': ['n', 'f:1.5'],
        },
        {
          'word': 'well-chosen',
          'numSyllables': 3,
          'tags': ['adj', 'f:0.0'],
        },
        {
          'word': 'Eden',
          'numSyllables': 2,
          'tags': ['prop', 'f:5.0'],
        },
        {'word': 'nofreq', 'numSyllables': 2},
      ], properOnly: true).map((w) => w.word),
      ['glad', 'halcyon'],
    );
  });

  test('AppState saves, tags by frequency, keeps entries on failed save', () async {
    final store = FakeStore();
    final s = AppState(store);
    await s.load();
    await s.saveLine(SavedLine(text: 'a', tags: ['x', 'y']));
    await s.saveLine(SavedLine(text: 'b', tags: ['y']));
    expect(s.allTags, ['y', 'x']);
    expect(s.lines.length, 2);

    store.fail = true;
    await s.savePoem(Poem(title: 'P'));
    expect(s.error, isNotNull);
    store.fail = false;
    await s.retry!();
    expect(s.error, isNull);
    expect(store.poems.length, 1);
  });

  test('every t() text has an English translation', () {
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final src = f.readAsStringSync();
      // Jeder Text in t(…), auch in Bedingungen wie t(n == 1 ? 'Silbe' : 'Silben'),
      // und Fehlermeldungen, die erst beim Anzeigen durch t() laufen.
      final calls = RegExp(r"\bt\(((?:[^()']|'[^']*'|\([^()]*\))*)\)").allMatches(src).map((m) => m[1]!);
      final errors = RegExp(r"(?:FormatException\(|error = )('[^']*')").allMatches(src).map((m) => m[1]!);
      for (final part in [...calls, ...errors]) {
        // Vergleiche wie _mode == 'poems' sind keine Texte.
        for (final lit in RegExp(r"'([^'$]+)'").allMatches(part.replaceAll(RegExp(r"[=!]=\s*'[^']*'"), ''))) {
          if (!enStrings.containsKey(lit[1])) missing.add(lit[1]!);
        }
      }
    }
    if (!enStrings.containsKey(privacyText)) missing.add('privacyText');
    if (!enStrings.containsKey(creditsText)) missing.add('creditsText');
    for (final v in [...rhymeKinds.values, ...soundKindsDe.values, ...meaningKindsDe.values]) {
      if (!enStrings.containsKey(v)) missing.add(v);
    }
    expect(missing, isEmpty);
  });

  test('syllable toggle is remembered', () async {
    final store = FakeStore();
    final s = AppState(store);
    await s.load();
    expect(s.showSyllables, isTrue);
    await s.toggleSyllables();
    final again = AppState(store);
    await again.load();
    expect(again.showSyllables, isFalse);
  });

  test('parses German synonyms from OpenThesaurus', () {
    final json = {
      'synsets': [
        {
          'terms': [
            {'term': 'Herz'},
            {'term': 'Mitgefühl'},
            {'term': 'alle Fäden laufen zusammen'},
            {'term': 'Kardio...'},
            {'term': 'Bindung (zu jemandem)'},
            {'term': '(wie) ein Häufchen Elend'},
          ],
        },
        {
          'terms': [
            {'term': 'Mitgefühl'},
            {'term': 'Empathie'},
          ],
        },
      ],
    };
    expect(parseOpenThesaurus(json, 'herz'), [
      (word: 'Mitgefühl', syllables: 3),
      (word: 'Bindung', syllables: 2),
      (word: 'Empathie', syllables: 3),
    ]);
    expect(parseOpenThesaurus({'error': 'x'}, 'herz'), isEmpty);
  });

  test('writing language is remembered', () async {
    final store = FakeStore();
    final s = AppState(store);
    await s.load();
    expect(s.writingLang, 'en');
    await s.setWritingLang('de');
    final again = AppState(store);
    await again.load();
    expect(again.writingLang, 'de');
  });

  test('parses a German poem from Wikisource', () {
    const page = """{{Textdaten
|AUTOR=[[Joseph von Eichendorff]]
|TITEL=Mondnacht
|BEARBEITUNGSSTAND=fertig
}}

<poem>
{{Seite|604||Mondnacht (Eichendorff) 1.jpg}} '''Mondnacht.'''

Es war, als hätt’ der Himmel
Die Erde still geküßt,

{{Zeile|5}} Die Luft ging durch die Felder,
Die Aehren wogten sacht,
</poem>

[[Kategorie:Gedicht]]""";
    expect(parseWikisourcePoem('Mondnacht', page), (
      title: 'Mondnacht',
      author: 'Joseph von Eichendorff',
      text: 'Es war, als hätt’ der Himmel\nDie Erde still geküßt,\n\nDie Luft ging durch die Felder,\nDie Aehren wogten sacht,',
    ));
    expect(parseWikisourcePoem('Gedichte (Heine)', '{{Textdaten\n|TITEL=Gedichte\n}}\n* [[Ein Gedicht]]'), isNull);
  });
}
