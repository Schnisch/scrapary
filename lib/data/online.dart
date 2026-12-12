import 'dart:convert';

import 'package:http/http.dart' as http;

/// Ein gefundener Text aus dem Internet.
typedef FoundText = ({String title, String author, String text});

/// Gefundenes Wort mit Silbenzahl (0 = unbekannt).
typedef FoundWord = ({String word, int syllables});

/// Wort-Suchen bei Datamuse (nur Englisch). Der Schlüssel ist der API-Parameter.
const soundKinds = {'rel_rhy': 'Reime', 'rel_nry': 'Fast-Reime', 'sl': 'Klingt ähnlich'};
const meaningKinds = {'rel_syn': 'Synonyme', 'ml': 'Ähnliche Bedeutung'};
const rhymeKinds = {...soundKinds, ...meaningKinds};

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

/// Reime, Fast-Reime usw. (Datamuse). [kind] ist ein Schlüssel aus [rhymeKinds].
Future<List<FoundWord>> searchWords(String word, String kind, {http.Client? client}) async {
  assert(rhymeKinds.containsKey(kind));
  final c = client ?? http.Client();
  try {
    final json = await _getJson(
      c,
      Uri.https('api.datamuse.com', '/words', {kind: word.trim().toLowerCase(), 'md': 'sf', 'max': '200'}),
    );
    return parseWords(json, properOnly: meaningKinds.containsKey(kind));
  } finally {
    if (client == null) c.close();
  }
}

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
