/// Ein eigenes Gedicht.
class Poem {
  Poem({this.id, this.title = '', this.body = '', DateTime? updated}) : updated = updated ?? DateTime.now();

  int? id;
  String title;
  String body;
  DateTime updated;

  Map<String, Object?> toJson() => {'id': id, 'title': title, 'body': body, 'updated': updated.toIso8601String()};

  factory Poem.fromJson(Map<String, dynamic> j) => Poem(
    id: j['id'] as int?,
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    updated: DateTime.tryParse(j['updated'] as String? ?? '') ?? DateTime.now(),
  );
}

/// Eine gesammelte Lieblingszeile (eine oder mehrere Zeilen Text) mit Quelle, Kommentar und Tags.
class SavedLine {
  SavedLine({this.id, this.text = '', this.source = '', this.comment = '', this.tags = const [], DateTime? created})
    : created = created ?? DateTime.now();

  int? id;
  String text;
  String source;
  String comment;
  List<String> tags;
  DateTime created;

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    'source': source,
    'comment': comment,
    'tags': tags,
    'created': created.toIso8601String(),
  };

  factory SavedLine.fromJson(Map<String, dynamic> j) => SavedLine(
    id: j['id'] as int?,
    text: j['text'] as String? ?? '',
    source: j['source'] as String? ?? '',
    comment: j['comment'] as String? ?? '',
    tags: parseTags((j['tags'] as List? ?? const []).join(',')),
    created: DateTime.tryParse(j['created'] as String? ?? '') ?? DateTime.now(),
  );

  /// Freitextsuche über Text, Quelle, Kommentar und Tags.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '$text\n$source\n$comment\n${tags.join(' ')}'.toLowerCase().contains(q);
  }
}

/// „Liebe, #Herbst , liebe“ → [liebe, herbst]: klein, ohne #, ohne Doppelte.
List<String> parseTags(String input) => {
  for (final t in input.split(RegExp(r'[,\s]+')))
    if (t.replaceAll('#', '').trim().isNotEmpty) t.replaceAll('#', '').trim().toLowerCase(),
}.toList();
