import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Speicher-Schnittstelle; in Tests durch einen Fake ersetzbar.
abstract class Store {
  Future<List<Poem>> loadPoems();
  Future<int> savePoem(Poem p);
  Future<void> deletePoem(int id);
  Future<List<SavedLine>> loadLines();
  Future<int> saveLine(SavedLine l);
  Future<void> deleteLine(int id);

  /// Ersetzt alles in einer Transaktion (Wiederherstellen): alles oder nichts.
  Future<void> replaceAll(List<Poem> poems, List<SavedLine> lines);

  /// Einstellungen (Schlüssel → Text); `null`, wenn nie gesetzt.
  Future<String?> loadSetting(String key);
  Future<void> saveSetting(String key, String value);
}

/// SQLite (`verso.db` im privaten App-Ordner; alter App-Name, Dateiname bleibt, damit Daten erhalten bleiben). Ganze Datensätze als JSON in `data`.
class SqliteStore implements Store {
  Future<Database>? _db;

  /// Öffnet einmal; scheitert das, wird beim nächsten Zugriff erneut versucht.
  Future<Database> _database() => _db ??= _open().catchError((Object e) {
    _db = null;
    throw e;
  });

  Future<Database> _open() async => openDatabase(
    '${await getDatabasesPath()}/verso.db',
    version: 2,
    onCreate: (db, _) async {
      await db.execute('CREATE TABLE poems (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
      await db.execute('CREATE TABLE lines (id INTEGER PRIMARY KEY, data TEXT NOT NULL)');
      await db.execute(_settingsTable);
    },
    // Neue Schema-Version: hier je Version einen Upgrade-Schritt ergänzen, nie Tabellen verwerfen.
    onUpgrade: (db, from, _) async {
      if (from < 2) await db.execute(_settingsTable);
    },
  );

  static const _settingsTable = 'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)';

  @override
  Future<String?> loadSetting(String key) async {
    final rows = await (await _database()).query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  @override
  Future<void> saveSetting(String key, String value) async => (await _database()).insert('settings', {
    'key': key,
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<Map<String, dynamic>>> _load(String table) async => [
    for (final r in await (await _database()).query(table, orderBy: 'id DESC'))
      {...jsonDecode(r['data']! as String) as Map<String, dynamic>, 'id': r['id']},
  ];

  Future<int> _save(DatabaseExecutor db, String table, int? id, Map<String, Object?> json) => db.insert(table, {
    'id': id,
    'data': jsonEncode(json..remove('id')),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<List<Poem>> loadPoems() async => [for (final j in await _load('poems')) Poem.fromJson(j)];

  @override
  Future<int> savePoem(Poem p) async => _save(await _database(), 'poems', p.id, p.toJson());

  @override
  Future<void> deletePoem(int id) async => (await _database()).delete('poems', where: 'id = ?', whereArgs: [id]);

  @override
  Future<List<SavedLine>> loadLines() async => [for (final j in await _load('lines')) SavedLine.fromJson(j)];

  @override
  Future<int> saveLine(SavedLine l) async => _save(await _database(), 'lines', l.id, l.toJson());

  @override
  Future<void> deleteLine(int id) async => (await _database()).delete('lines', where: 'id = ?', whereArgs: [id]);

  @override
  Future<void> replaceAll(List<Poem> poems, List<SavedLine> lines) async =>
      (await _database()).transaction((txn) async {
        await txn.delete('poems');
        await txn.delete('lines');
        for (final p in poems) {
          await _save(txn, 'poems', p.id, p.toJson());
        }
        for (final l in lines) {
          await _save(txn, 'lines', l.id, l.toJson());
        }
      });
}
