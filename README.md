# Scrapary

Write poems, collect your favourite lines, find rhymes. Android (Flutter).

- **Write** – your own poems; the ♪ button in the editor looks up rhymes for the word before the cursor and inserts the one you tap.
- **Discover** – search classic poems (PoetryDB) or song lyrics (LRCLIB), or paste any text. Tap lines to select them and save them with a comment and tags.
- **Lines** – your collection. Search text, comments and tags, or tap a tag to filter.
- **Rhymes** – rhymes, near rhymes and sound-alikes (Datamuse, English only), grouped by syllables.
- **Synonyms** – synonyms and words with a similar meaning (Datamuse, English only).

Privacy: no account, no tracking, no cloud backup. Only search terms go to the services above. Daily automatic backups go to the hidden folder `Documents/.scrapary` (last 14 days, kept after uninstall). Manual export/restore (JSON) is in the ⋮ menu; restore also reads backups from the old Verso version.

## Develop

```
flutter test
flutter analyze
flutter run
```

Release builds need `android/key.properties` (git-ignored) pointing to your signing key.
