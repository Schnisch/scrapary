import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrapary/data/models.dart';
import 'package:scrapary/services/auto_backup.dart';
import 'package:scrapary/state/app_state.dart';

import 'logic_test.dart' show FakeStore;

void main() {
  late Directory tmp;
  setUp(() async => tmp = await Directory.systemTemp.createTemp('scrapary'));
  tearDown(() => tmp.delete(recursive: true));

  List<String> names(String dir) => Directory(dir).listSync().map((f) => f.uri.pathSegments.last).toList()..sort();

  test('one file per day, newest 14 kept', () async {
    final dir = '${tmp.path}/b';
    for (var day = 1; day <= 20; day++) {
      await writeAutoBackup('day $day', now: DateTime(2026, 3, day), dirs: [dir]);
    }
    await writeAutoBackup('day 20 again', now: DateTime(2026, 3, 20, 18), dirs: [dir]);
    final files = names(dir);
    expect(files.length, keepBackups);
    expect(files.first, 'scrapary-2026-03-07.json');
    expect(File('$dir/scrapary-2026-03-20.json').readAsStringSync(), 'day 20 again');
  });

  test('falls back to the next folder', () async {
    final blocker = File('${tmp.path}/file')..writeAsStringSync('x'); // a file, so no folder can be created here
    final used = await writeAutoBackup('{}', now: DateTime(2026), dirs: ['${blocker.path}/sub', '${tmp.path}/ok']);
    expect(used, '${tmp.path}/ok');
    expect(names(used), ['scrapary-2026-01-01.json']);
  });

  test('AppState never backs up empty data', () async {
    final written = <String>[];
    final s = AppState(
      FakeStore(),
      backupWriter: (json) async {
        written.add(json);
        return '';
      },
    );
    await s.load();
    await s.autoBackup();
    expect(written, isEmpty);
    await s.saveLine(SavedLine(text: 'a'));
    await s.autoBackup();
    expect(written.single, contains('"text": "a"'));
  });
}
