import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrapary/data/german.dart';
import 'package:scrapary/data/syllables.dart';

void main() {
  setUpAll(
    () => setGermanData(
      File('assets/de/hyphenation.txt').readAsStringSync(),
      File('assets/de/words.txt').readAsStringSync(),
    ),
  );

  test('counts syllables of common English words', () {
    const words = {
      'a': 1,
      'the': 1,
      'love': 1,
      'loved': 1,
      'lovely': 2,
      'table': 2,
      'happy': 2,
      'yellow': 2,
      'wanted': 2,
      'walked': 1,
      'makes': 1,
      'boxes': 2,
      'pages': 2,
      'free': 1,
      'blue': 1,
      'tries': 1,
      'radio': 3,
      'piano': 3,
      'nation': 2,
      'social': 2,
      'precious': 2,
      'glorious': 3,
      'beautiful': 3,
      'going': 2,
      'flying': 2,
      'seeing': 2,
      'heaven': 2,
      'feathers': 2,
      'thing': 1,
      'careful': 2,
      'homeless': 2,
      'different': 3,
      'usual': 3,
      'guard': 1,
      'quarter': 2,
      'poem': 2,
      "don't": 1,
      'evening': 2,
      'remember': 3,
      'whispered': 2,
      'silence': 2,
      'shadows': 2,
      'morning': 2,
    };
    final wrong = {
      for (final MapEntry(:key, :value) in words.entries)
        if (countSyllables(key) != value) key: countSyllables(key),
    };
    expect(wrong, isEmpty);
  });

  test('counts a whole line', () {
    expect(lineSyllables('Hope is the thing with feathers'), 7);
    expect(lineSyllables('Shall I compare thee to a summer’s day?'), 10);
    expect(lineSyllables('   '), 0);
  });

  test('counts syllables of German words', () {
    const words = {
      'Herz': 1,
      'Liebe': 2,
      'Sonne': 2,
      'Nacht': 1,
      'Feuer': 2,
      'Bauer': 2,
      'Theater': 3,
      'Idee': 2,
      'Melodie': 3,
      'Melodien': 4,
      'Ferien': 3,
      'Bäume': 2,
      'Freude': 2,
      'Abend': 2,
      'Mädchen': 2,
      'Schmetterling': 3,
      'Wiese': 2,
      'Eis': 1,
      'Augenblick': 3,
      'Sehnsucht': 2,
      'Glück': 1,
      'Träume': 2,
      'Einsamkeit': 3,
      'Regenbogen': 4,
      'Poesie': 3,
      'Ozean': 3,
      'Museum': 3,
      'Yacht': 1,
      'heute': 2,
      'Familie': 4,
      'Familien': 4,
      'geehrt': 2,
      'Studie': 3,
      'Fantasie': 3,
      'beeilen': 3,
      'Straße': 2,
      'Häuser': 2,
    };
    final wrong = {
      for (final MapEntry(:key, :value) in words.entries)
        if (countSyllablesDe(key) != value) key: countSyllablesDe(key),
    };
    expect(wrong, isEmpty);
    expect(lineSyllables('Ich liebe dich, so wie du mich', german: true), 8);
    expect(lineSyllables('Über allen Gipfeln ist Ruh', german: true), 8);
  });
}
