import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'l10n/strings.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'ui/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized(); // sqflite braucht die Binding vor load()
  lang = PlatformDispatcher.instance.locale.languageCode == 'de' ? 'de' : 'en';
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
