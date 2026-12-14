import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrapary/data/german.dart';

void main() {
  setUpAll(
    () => setGermanData(
      File('assets/de/hyphenation.txt').readAsStringSync(),
      File('assets/de/words.txt').readAsStringSync(),
    ),
  );

  test('hyphenates German words', () {
    expect(germanHyphenator!.parts('Melodien'), ['Me', 'lo', 'dien']);
    expect(germanHyphenator!.parts('Schmetterling'), ['Schmet', 'ter', 'ling']);
  });

  test('rhyme keys start at the stressed vowel', () {
    expect(rhymeKey('Herz'), 'erz');
    expect(rhymeKey('März'), 'erz');
    expect(rhymeKey('Liebe'), 'iebe');
    expect(rhymeKey('gedacht'), 'acht');
    expect(rhymeKey('Schmerzen'), 'erzen');
    expect(rhymeKey('Idee'), 'ee');
  });

  test('finds rhymes for inflected forms, common words first', () {
    final herz = germanRhymes('Herz');
    expect(herz, containsAll(['schmerz', 'märz', 'scherz']));
    expect(herz, isNot(contains('herz')));
    expect(germanRhymes('Herzen'), contains('schmerzen'));
    expect(germanRhymes('liebte'), contains('verliebte'));
    expect(germanRhymes('Nacht'), containsAll(['acht', 'macht', 'gedacht']));
    expect(germanRank('macht'), lessThan(germanRank('pracht')));
    final near = germanRhymes('Nacht', near: true);
    expect(near, isNot(contains('macht')));
    expect(near, contains('satt'));
    final herzen = germanRhymes('Herzen', near: true);
    expect(herzen.take(10), contains('werden'));
  });
}
