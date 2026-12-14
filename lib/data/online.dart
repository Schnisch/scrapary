import 'dart:convert';

import 'package:http/http.dart' as http;

import 'german.dart';
import 'syllables.dart';

/// Ein gefundener Text aus dem Internet.
typedef FoundText = ({String title, String author, String text});

/// Gefundenes Wort mit Silbenzahl (0 = unbekannt).
typedef FoundWord = ({String word, int syllables});

/// Wort-Suchen bei Datamuse (nur Englisch). Der Schlüssel ist der API-Parameter.
const soundKinds = {'rel_rhy': 'Reime', 'rel_nry': 'Fast-Reime', 'sl': 'Klingt ähnlich'};
const meaningKinds = {'rel_syn': 'Synonyme', 'ml': 'Ähnliche Bedeutung'};
const rhymeKinds = {...soundKinds, ...meaningKinds};

/// Deutsch: Reime offline aus der gebündelten Wortliste, Synonyme von OpenThesaurus.
const soundKindsDe = {'de_rhy': 'Reime', 'de_nry': 'Fast-Reime'};
const meaningKindsDe = {'de_syn': 'Synonyme'};

/// Wort-Suchen für die Schreibsprache ('en' oder 'de').
Map<String, String> soundKindsFor(String lang) => lang == 'de' ? soundKindsDe : soundKinds;
Map<String, String> meaningKindsFor(String lang) => lang == 'de' ? meaningKindsDe : meaningKinds;
Map<String, String> wordKindsFor(String lang) => {...soundKindsFor(lang), ...meaningKindsFor(lang)};

const _timeout = Duration(seconds: 15);
// LRCLIB bittet um einen eigenen User-Agent.
const _headers = {'User-Agent': 'Scrapary poetry app'};

Future<Object?> _getJson(http.Client client, Uri uri) async {
  final res = await client.get(uri, headers: _headers).timeout(_timeout);
  if (res.statusCode == 404) return const [];
  if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}', uri);
  return jsonDecode(utf8.decode(res.bodyBytes));
}

/// Klassische, gemeinfreie Gedichte (PoetryDB): Suche in Titel und Autor.
Future<List<FoundText>> searchPoems(String query, {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final q = Uri.encodeComponent(query.trim());
    final results = await Future.wait([
      _getJson(c, Uri.parse('https://poetrydb.org/title/$q')),
      _getJson(c, Uri.parse('https://poetrydb.org/author/$q')),
    ]);
    final seen = <String>{};
    return [
      for (final r in results)
        for (final p in parsePoems(r))
          if (seen.add('${p.title}|${p.author}')) p,
    ].take(50).toList();
  } finally {
    if (client == null) c.close();
  }
}

/// PoetryDB liefert eine Liste oder bei „nicht gefunden“ ein Objekt mit `status`.
List<FoundText> parsePoems(Object? json) => json is! List
    ? const []
    : [
        for (final p in json.whereType<Map<String, dynamic>>())
          (
            title: p['title'] as String? ?? '',
            author: p['author'] as String? ?? '',
            text: (p['lines'] as List? ?? const []).join('\n'),
          ),
      ];

/// Gemeinfreie deutsche Gedichte aus Wikisource: Volltextsuche in der Kategorie „Gedicht“,
/// Suchtreffer und ihr Text in einer Anfrage.
Future<List<FoundText>> searchPoemsDe(String query, {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final json = await _getJson(
      c,
      Uri.https('de.wikisource.org', '/w/api.php', {
        'action': 'query',
        'generator': 'search',
        'gsrsearch': '${query.trim()} incategory:Gedicht',
        'gsrnamespace': '0',
        'gsrlimit': '25',
        'prop': 'revisions',
        'rvprop': 'content',
        'rvslots': 'main',
        'format': 'json',
        'formatversion': '2',
      }),
    );
    final pages = switch (json) {
      {'query': {'pages': final List pages}} => pages.whereType<Map<String, dynamic>>().toList(),
      _ => <Map<String, dynamic>>[],
    }..sort((a, b) => (a['index'] as int? ?? 0).compareTo(b['index'] as int? ?? 0));
    return [
      for (final p in pages)
        if ((p['revisions'] as List?)?.firstOrNull case {'slots': {'main': {'content': final String text}}})
          ?parseWikisourcePoem(p['title'] as String? ?? '', text),
    ];
  } finally {
    if (client == null) c.close();
  }
}

/// Gedicht aus dem Wikitext einer Wikisource-Seite: Text aus den `<poem>`-Blöcken, Autor und Titel
/// aus der Vorlage „Textdaten“. Seiten ohne `<poem>` (Gedichtbände, Verzeichnisse) ergeben null.
FoundText? parseWikisourcePoem(String pageTitle, String wikitext) {
  final blocks = RegExp(r'<poem>(.*?)</poem>', dotAll: true).allMatches(wikitext).map((m) => _plainWikitext(m[1]!));
  final title = _plainWikitext(RegExp(r'^\|\s*TITEL\s*=(.*)$', multiLine: true).firstMatch(wikitext)?[1] ?? '');
  final author = _plainWikitext(RegExp(r'^\|\s*AUTOR\s*=(.*)$', multiLine: true).firstMatch(wikitext)?[1] ?? '');
  var lines = blocks.join('\n\n').split('\n');
  // Die Überschrift steht oft noch einmal im Text („Mondnacht.“).
  final heading = lines.indexWhere((l) => l.isNotEmpty);
  if (heading >= 0 && title.isNotEmpty && lines[heading].replaceAll(RegExp(r'[.\s]+$'), '') == title) {
    lines = lines.sublist(heading + 1);
  }
  final text = lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  if (text.isEmpty) return null;
  return (title: title.isEmpty ? pageTitle.replaceFirst(RegExp(r'\s*\(.*\)$'), '') : title, author: author, text: text);
}

/// Wiki-Auszeichnung entfernen: Vorlagen ({{Zeile|5}}), HTML, Fettdruck, Links ([[Ziel|Text]] → Text).
String _plainWikitext(String s) {
  var out = s;
  for (var before = ''; before != out;) {
    before = out;
    out = out.replaceAll(RegExp(r'\{\{[^{}]*\}\}'), ''); // innerste Vorlagen zuerst, bis keine mehr da sind
  }
  out = out
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll(RegExp("'{2,}"), '')
      .replaceAllMapped(RegExp(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]'), (m) => m[1]!);
  return out.split('\n').map((l) => l.trim()).join('\n').trim();
}

/// Songtexte (LRCLIB): Suche nach Titel und/oder Künstler.
Future<List<FoundText>> searchLyrics(String query, {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    return parseLyrics(await _getJson(c, Uri.https('lrclib.net', '/api/search', {'q': query.trim()})));
  } finally {
    if (client == null) c.close();
  }
}

List<FoundText> parseLyrics(Object? json) => json is! List
    ? const []
    : [
        for (final s in json.whereType<Map<String, dynamic>>())
          if ((s['plainLyrics'] as String? ?? '').trim().isNotEmpty)
            (
              title: s['trackName'] as String? ?? '',
              author: s['artistName'] as String? ?? '',
              text: (s['plainLyrics'] as String).trim(),
            ),
      ];

/// Reime, Synonyme usw. [kind] ist ein Schlüssel aus [rhymeKinds] (Datamuse, Englisch)
/// oder aus [soundKindsDe]/[meaningKindsDe] (Deutsch).
Future<List<FoundWord>> searchWords(String word, String kind, {http.Client? client}) async {
  assert(rhymeKinds.containsKey(kind) || soundKindsDe.containsKey(kind) || meaningKindsDe.containsKey(kind));
  final c = client ?? http.Client();
  try {
    if (kind == 'de_syn') return await _germanSynonyms(c, word.trim());
    if (kind.startsWith('de_')) {
      await loadGermanData();
      return [
        for (final w in germanRhymes(word.trim(), near: kind == 'de_nry')) (word: w, syllables: countSyllablesDe(w)),
      ];
    }
    final json = await _getJson(
      c,
      Uri.https('api.datamuse.com', '/words', {kind: word.trim().toLowerCase(), 'md': 'sf', 'max': '200'}),
    );
    return parseWords(json, properOnly: meaningKinds.containsKey(kind));
  } finally {
    if (client == null) c.close();
  }
}

/// Synonyme von OpenThesaurus, gebräuchliche Wörter zuerst (sonst bleibt die Reihenfolge von OpenThesaurus).
Future<List<FoundWord>> _germanSynonyms(http.Client c, String word) async {
  final json = await _getJson(
    c,
    Uri.https('www.openthesaurus.de', '/synonyme/search', {'q': word, 'format': 'application/json'}),
  );
  await loadGermanData();
  final ranked = [...parseOpenThesaurus(json, word).indexed]
    ..sort(
      (a, b) => switch (germanRank(a.$2.word).compareTo(germanRank(b.$2.word))) {
        0 => a.$1.compareTo(b.$1),
        final c => c,
      },
    );
  return [for (final (_, w) in ranked) w];
}

/// OpenThesaurus: alle Begriffe aller Bedeutungen; nur Einzelwörter, ohne das Suchwort selbst.
List<FoundWord> parseOpenThesaurus(Object? json, String query) {
  final synsets = json is Map<String, dynamic> ? json['synsets'] : null;
  if (synsets is! List) return const [];
  final seen = {query.toLowerCase()};
  return [
    for (final s in synsets.whereType<Map<String, dynamic>>())
      for (final term in (s['terms'] as List? ?? const []).whereType<Map<String, dynamic>>())
        if (term['term'] case final String raw)
          // Hinweise in Klammern weglassen: „Bindung (zu jemandem)“ → Bindung, „deprimiert (sein)“ → deprimiert.
          if (raw.replaceAll(RegExp(r'\([^)]*\)'), '').trim() case final w)
            if (_germanWord.hasMatch(w) && seen.add(w.toLowerCase())) (word: w, syllables: countSyllablesDe(w)),
  ];
}

final _germanWord = RegExp(r'^[A-Za-zÄÖÜäöüß]+$');

/// Seltener als das (pro Million Wörter) gilt als veraltet oder Fachwort, z. B. „paradisiacal“, „riant“.
const minFrequency = 0.1;
final _plainWord = RegExp(r'^[a-z]+$');

/// [properOnly]: nur echte Einzelwörter – keine Wortgruppen („black market“), Bindestriche,
/// Eigennamen oder sehr seltene Wörter. Für Synonyme; Reime bleiben ungefiltert.
List<FoundWord> parseWords(Object? json, {bool properOnly = false}) => json is! List
    ? const []
    : [
        for (final w in json.whereType<Map<String, dynamic>>())
          if (w['word'] case final String word)
            if (!properOnly || (_plainWord.hasMatch(word) && _frequency(w) >= minFrequency))
              (word: word, syllables: w['numSyllables'] as int? ?? 0),
      ];

/// Datamuse liefert die Häufigkeit als Tag „f:12.34“; fehlt sie, gilt das Wort als selten.
double _frequency(Map<String, dynamic> w) {
  final tags = w['tags'];
  if (tags is! List) return 0;
  for (final t in tags) {
    if (t is String && t.startsWith('f:')) return double.tryParse(t.substring(2)) ?? 0;
  }
  return 0;
}
