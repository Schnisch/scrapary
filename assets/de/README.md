# German data

Both files are bundled into the app and used only offline, when the writing language is German.

## words.txt

The 50,000 most frequent German words from OpenSubtitles 2018, most frequent first.

- Source: FrequencyWords by Hermit Dave, `content/2018/de/de_50k.txt`,
  https://github.com/hermitdave/FrequencyWords
- License: CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).
  This adapted file is shared under the same license.
- Changes: the counts were removed, and only lines that are a single word of at least two letters
  (`a–z`, `ä ö ü ß`) were kept:
  `grep -E "^[a-zäöüß]{2,} [0-9]+$" de_50k.txt | cut -d' ' -f1`

## hyphenation.txt

German hyphenation patterns (reformed spelling, 2006), used to count syllables.

- Source: `hyph-utf8/tex/generic/hyph-utf8/patterns/txt/hyph-de-1996.pat.txt` from
  https://github.com/hyphenation/tex-hyphen (Trennmuster project, https://github.com/hyphenation/wortliste)
- Authors: Deutschsprachige Trennmustermannschaft (trennmuster@dante.de)
- License: MIT, Copyright (c) 2013-2024. Unchanged. The full license text is shown in the app under ⋮ → Credits → Licenses.
