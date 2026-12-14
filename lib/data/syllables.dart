/// Silben zählen für englische Verse – offline, damit die Zahl beim Tippen sofort stimmt.
///
/// shortcut: Faustregeln plus kleine Ausnahmeliste, liegt bei seltenen Wörtern mal um eine Silbe daneben;
/// bei Bedarf ein Aussprache-Wörterbuch (CMU, ~3 MB) einbauen.
library;

import 'german.dart';

const _exceptions = {
  'poem': 2,
  'poems': 2,
  'poet': 2,
  'poets': 2,
  'poetry': 3,
  'quiet': 2,
  'science': 2,
  'idea': 3,
  'ideas': 3,
  'area': 3,
  'create': 2,
  'every': 2,
  'evening': 2,
  'business': 2,
  'someone': 2,
  'something': 2,
  'sometimes': 2,
  'somewhere': 2,
  'everyone': 3,
  'everything': 3,
  'everywhere': 3,
  'people': 2,
  'onion': 2,
  'fire': 1,
  'hour': 1,
  'hours': 1,
  'our': 1,
  'being': 2,
  'lion': 2,
  'real': 1,
  'naive': 2,
  'video': 3,
};

final _vowelGroup = RegExp('[aeiouy]+');
// Zwei Vokale, die getrennt gesprochen werden (ra-di-o, pi-a-no); nicht in -tion/-cial/-sion oder nach q/g.
final _hiatus = RegExp('(?<![tcsxqg])(ia|io|iu|ii)|(?<![qg])(ua|uo)');

int countSyllables(String word) {
  var w = word.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  if (w.isEmpty) return 0;
  if (_exceptions[w] case final n?) return n;
  if (w.length <= 3) return 1;

  var extra = 0;
  if (RegExp('[aeiouy]ing\$').hasMatch(w)) extra++; // be-ing, go-ing, fly-ing
  if (RegExp('[^aeiou]e(ly|ment|ful|ness|less)\$').hasMatch(w)) {
    w = w.replaceFirstMapped(RegExp('e(ly|ment|ful|ness|less)\$'), (m) => m[1]!); // love-ly
  } else if (w.endsWith('ed') && !RegExp('[td]ed\$').hasMatch(w)) {
    w = w.substring(0, w.length - 2); // walked; aber want-ed
  } else if (w.endsWith('es') && !RegExp('(s|x|z|ch|sh|c|g)es\$').hasMatch(w)) {
    w = w.substring(0, w.length - 2); // makes; aber box-es
  } else if (w.endsWith('e') && !w.endsWith('ee') && !RegExp('[^aeiouy]le\$').hasMatch(w)) {
    w = w.substring(0, w.length - 1); // love; aber ta-ble
  }
  if (w.startsWith('y')) w = w.substring(1); // y am Anfang ist ein Konsonant: yel-low

  final n = _vowelGroup.allMatches(w).length + _hiatus.allMatches(w).length + extra;
  return n < 1 ? 1 : n;
}

// -ie nach unbetonter Silbe wird i-e gesprochen; die Silbentrennung trennt das einzelne e nicht ab.
const _deExceptions = {
  'familie': 4,
  'linie': 3,
  'lilie': 3,
  'serie': 3,
  'studie': 3,
  'arie': 3,
  'aktie': 3,
  'grazie': 3,
  'kastanie': 4,
  'komödie': 4,
  'tragödie': 4,
  'historie': 4,
  'petersilie': 5,
  'akazie': 4,
  'pinie': 3,
};

/// Silben eines deutschen Worts: Silbentrennung (wie in Textverarbeitungen), dann Silbenkerne je Teil zählen,
/// denn die Trennung lässt einzelne Vokale stehen (Thea-ter, Oze-an).
int countSyllablesDe(String word) {
  final w = word.toLowerCase().replaceAll(RegExp('[^a-zäöüß]'), '').replaceFirst(RegExp('^y(?=[aeiou])'), '');
  if (w.isEmpty) return 0;
  if (_deExceptions[w.replaceFirst(RegExp(r'n$'), '')] case final n?) return n; // auch Familien, Linien
  final parts = germanHyphenator?.parts(w) ?? [w];
  var n = parts.fold(0, (sum, p) => sum + vowelNuclei(p).length);
  if (parts.last.length > 3 && parts.last.endsWith('ien')) n++; // Me-lo-dien: i-en
  return n < 1 ? 1 : n;
}

final _wordPattern = RegExp(r"[A-Za-zÄÖÜäöüß'’]+");

/// Silben einer Verszeile; 0 für leere Zeilen.
int lineSyllables(String line, {bool german = false}) =>
    _wordPattern.allMatches(line).fold(0, (sum, m) => sum + (german ? countSyllablesDe(m[0]!) : countSyllables(m[0]!)));
