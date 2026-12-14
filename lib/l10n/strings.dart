// shortcut: einfache Map statt gen-l10n/ARB; reicht für 2 Sprachen, bei mehr Sprachen auf flutter gen-l10n umstellen.

/// Aktuelle Sprache. Die App ist englisch; die deutschen Texte bleiben als Schlüssel für einen möglichen Deutsch-Modus.
String lang = 'en';

/// Übersetzt einen deutschen Text.
String t(String de) => lang == 'en' ? (enStrings[de] ?? de) : de;

/// „12.3.2026“ bzw. „3/12/2026“
String formatDate(DateTime d) => lang == 'en' ? '${d.month}/${d.day}/${d.year}' : '${d.day}.${d.month}.${d.year}';

const privacyText =
    'Deine Gedichte, Zeilen, Kommentare und Tags bleiben nur auf diesem Handy. Es gibt kein Konto, '
    'keine Werbung und kein Tracking, und die App macht keine Cloud-Sicherung.\n\n'
    'Nur wenn du suchst, schickt die App deinen Suchbegriff an den jeweiligen Dienst: '
    'PoetryDB (Gedichte), LRCLIB (Songtexte) oder Datamuse (Reime). Diese Dienste sehen dabei deine IP-Adresse. '
    'Deine gespeicherten Texte werden nie gesendet.\n\n'
    'Die App sichert sich täglich automatisch in den versteckten Ordner „Documents/.scrapary“ auf diesem Handy '
    '(die letzten 14 Tage). Dieser Ordner bleibt auch nach dem Deinstallieren erhalten. '
    'Für einen Handywechsel exportiere eine Sicherung über das Menü.';

const enStrings = {
  'Schreiben': 'Write',
  'Entdecken': 'Discover',
  'Zeilen': 'Lines',
  'Reime': 'Rhymes',
  'Mehr': 'More',
  'Deine Gedichte und Entwürfe': 'Your poems and drafts',
  'Gedichte und Songtexte finden': 'Find poems and lyrics',
  'Deine gesammelten Lieblingszeilen': 'Your collected favourite lines',
  'Reime und Klänge für deine Verse': 'Rhymes and sounds for your verses',
  'Andere Worte für dasselbe Gefühl': 'Other words for the same feeling',
  'Neues Gedicht': 'New poem',
  'Noch keine Gedichte. Fang einfach an.': 'No poems yet. Just start writing.',
  'Ohne Titel': 'Untitled',
  'Titel': 'Title',
  'Deine Verse …': 'Your verses …',
  'Reime finden': 'Find rhymes',
  'Gedicht löschen?': 'Delete poem?',
  'Abbrechen': 'Cancel',
  'Löschen': 'Delete',
  'Speichern': 'Save',
  'Gedichte': 'Poems',
  'Songtexte': 'Lyrics',
  'Einfügen': 'Paste',
  'Text von einer Webseite kopieren und hier einfügen.': 'Copy text from a website and paste it here.',
  'Quelle (Titel – Autor)': 'Source (title – author)',
  'Text einfügen': 'Paste text',
  'Zeilen auswählen': 'Choose lines',
  'Titel oder Dichter (Englisch)': 'Title or poet',
  'Songtitel und/oder Künstler': 'Song title and/or artist',
  'Klassische, gemeinfreie Gedichte von PoetryDB.': 'Classic public-domain poems from PoetryDB.',
  'Suchen': 'Search',
  'Keine Verbindung. Bist du online?': 'No connection. Are you online?',
  'Nichts gefunden.': 'Nothing found.',
  'Tippe auf Zeilen, um sie auszuwählen.': 'Tap lines to select them.',
  'Zeile speichern': 'Save line',
  'Zeile bearbeiten': 'Edit line',
  'In deiner Sammlung gespeichert.': 'Saved to your collection.',
  'Die Zeile(n)': 'The line(s)',
  'Dein Kommentar: Was berührt dich daran?': 'Your comment: what moves you about it?',
  'Tags, mit Komma getrennt': 'Tags, separated by commas',
  'Zeile hinzufügen': 'Add line',
  'Suchen – Text, Kommentar oder Tag': 'Search – text, comment or tag',
  'Leeren': 'Clear',
  'Noch keine Lieblingszeilen. Unter „Entdecken“ findest du Gedichte und Songtexte.':
      'No favourite lines yet. Find poems and lyrics under “Discover”.',
  'Fast-Reime': 'Near rhymes',
  'Klingt ähnlich': 'Sounds like',
  'Synonyme': 'Synonyms',
  'Gespeicherte Zeilen': 'Saved lines',
  'Ins Gedicht einfügen': 'Insert into poem',
  'Silbenzahl anzeigen': 'Show syllable count',
  'Silbenzahl ausblenden': 'Hide syllable count',
  'Ähnliche Bedeutung': 'Similar meaning',
  'Wort (Englisch)': 'Word (English)',
  'kopiert': 'copied',
  'Weitere': 'Other',
  'Silbe': 'syllable',
  'Silben': 'syllables',
  'Sicherung exportieren': 'Export backup',
  'Sicherung wiederherstellen': 'Restore backup',
  'Sicherung wiederherstellen?': 'Restore backup?',
  'Alles auf diesem Handy wird durch die Sicherung ersetzt.':
      'Everything on this phone will be replaced by the backup.',
  'Wiederherstellen': 'Restore',
  'Sicherung wiederhergestellt.': 'Backup restored.',
  'Die Sicherung konnte nicht gespeichert werden.': 'The backup could not be saved.',
  'Die Datei konnte nicht geöffnet werden.': 'The file could not be opened.',
  'Keine gültige Sicherungsdatei.': 'Not a valid backup file.',
  'Keine Scrapary-Sicherung.': 'Not a Scrapary backup.',
  'Die Sicherungsdatei ist beschädigt.': 'The backup file is damaged.',
  'Wiederherstellen fehlgeschlagen. Deine bisherigen Daten sind unverändert.':
      'Restore failed. Your existing data is unchanged.',
  'Speichern fehlgeschlagen. Ist der Gerätespeicher voll?': 'Saving failed. Is the device storage full?',
  'Schließen': 'Close',
  'Erneut versuchen': 'Try again',
  'Datenschutz': 'Privacy',
  'OK': 'OK',
  privacyText:
      'Your poems, lines, comments and tags stay on this phone only. There is no account, '
      'no ads and no tracking, and the app makes no cloud backup.\n\n'
      'Only when you search does the app send your search term to the service in question: '
      'PoetryDB (poems), LRCLIB (lyrics) or Datamuse (rhymes). These services see your IP address. '
      'Your saved texts are never sent.\n\n'
      'The app backs itself up daily to the hidden folder “Documents/.scrapary” on this phone '
      '(the last 14 days). This folder is kept even if you uninstall the app. '
      'To move to a new phone, export a backup from the menu.',
};
