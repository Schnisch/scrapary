import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized(); // sqflite braucht die Binding vor load()
  LicenseRegistry.addLicense(_dataLicenses);
  final state = AppState(SqliteStore());
  state.load().then((_) => state.autoBackup());
  runApp(ScraparyApp(state));
}

class ScraparyApp extends StatelessWidget {
  const ScraparyApp(this.state, {super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Scrapary',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: ListenableBuilder(
      listenable: state,
      builder: (_, _) => state.loaded || state.error != null
          ? HomePage(state)
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
  );
}

/// Lizenzen der gebündelten deutschen Daten (assets/de), für die Lizenzseite unter ⋮ → Credits.
Stream<LicenseEntry> _dataLicenses() async* {
  yield const LicenseEntryWithLineBreaks(
    ['German hyphenation patterns (Trennmuster)'],
    '''
Copyright (c) 2013-2024 Deutschsprachige Trennmustermannschaft (trennmuster@dante.de)

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''',
  );
  yield const LicenseEntryWithLineBreaks(
    ['German word list (FrequencyWords)'],
    '''
FrequencyWords by Hermit Dave, https://github.com/hermitdave/FrequencyWords
Data from OpenSubtitles 2018 (http://www.opensubtitles.org).

Licensed under the Creative Commons Attribution-ShareAlike 4.0 International License (CC BY-SA 4.0): https://creativecommons.org/licenses/by-sa/4.0/

Changes: frequency counts removed; only single words of at least two letters kept. The shortened list is shared under the same license.''',
  );
}
