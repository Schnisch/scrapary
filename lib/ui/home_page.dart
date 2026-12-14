import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup.dart';
import '../data/models.dart';
import '../data/online.dart';
import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'discover/discover_tab.dart';
import 'lines/lines_tab.dart';
import 'widgets/rhyme_panel.dart';
import 'write/write_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage(this.state, {super.key});

  final AppState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: widget.state.autoBackup);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  static const _titles = ['Schreiben', 'Entdecken', 'Zeilen', 'Reime', 'Synonyme'];

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export() async {
    final s = widget.state;
    try {
      final now = DateTime.now();
      await FilePicker.saveFile(
        fileName: 'scrapary-backup-${now.year}-${now.month}-${now.day}.json',
        bytes: utf8.encode(exportBackup(s.poems, s.lines, now: now)),
        mimeType: 'application/json',
        dialogTitle: t('Sicherung exportieren'),
      );
    } catch (_) {
      _message(t('Die Sicherung konnte nicht gespeichert werden.'));
    }
  }

  Future<void> _restore() async {
    final ({List<Poem> poems, List<SavedLine> lines}) backup;
    try {
      final files = await FilePicker.pickFiles(dialogTitle: t('Sicherung wiederherstellen'));
      if (files.isEmpty) return;
      backup = parseBackup(utf8.decode(await files.first.readAsBytes()));
    } on FormatException catch (e) {
      return _message(t(e.message));
    } catch (_) {
      return _message(t('Die Datei konnte nicht geöffnet werden.'));
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(t('Sicherung wiederherstellen?')),
        content: Text(
          '${backup.poems.length} ${t('Gedichte')}, ${backup.lines.length} ${t('Zeilen')}.\n\n'
          '${t('Alles auf diesem Handy wird durch die Sicherung ersetzt.')}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(t('Abbrechen'))),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(t('Wiederherstellen'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.state.restore(backup.poems, backup.lines);
      _message(t('Sicherung wiederhergestellt.'));
    } catch (_) {
      _message(t('Wiederherstellen fehlgeschlagen. Deine bisherigen Daten sind unverändert.'));
    }
  }

  void _language() => showDialog<void>(
    context: context,
    builder: (d) => SimpleDialog(
      title: Text(t('Schreibsprache')),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(t('Gilt für Reime, Synonyme und die Silbenzahl.'), style: metaStyle),
        ),
        for (final (code, name) in [('en', 'Englisch'), ('de', 'Deutsch')])
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () {
              widget.state.setWritingLang(code);
              Navigator.pop(d);
            },
            child: Row(
              children: [
                Expanded(child: Text(t(name))),
                if (widget.state.writingLang == code) const Icon(Icons.check, color: primary),
              ],
            ),
          ),
      ],
    ),
  );

  void _credits() => showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(t('Credits')),
      content: SingleChildScrollView(child: Text(t(creditsText))),
      actions: [
        TextButton(
          onPressed: () => showLicensePage(context: context, applicationName: 'Scrapary'),
          child: Text(t('Lizenzen')),
        ),
        TextButton(onPressed: () => Navigator.pop(d), child: Text(t('OK'))),
      ],
    ),
  );

  void _privacy() => showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(t('Datenschutz')),
      content: SingleChildScrollView(child: Text(t(privacyText))),
      actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(t('OK')))],
    ),
  );

  static const _subtitles = [
    'Deine Gedichte und Entwürfe',
    'Gedichte und Songtexte finden',
    'Deine gesammelten Lieblingszeilen',
    'Reime und Klänge für deine Verse',
    'Andere Worte für dasselbe Gefühl',
  ];

  Widget _header() => Container(
    decoration: const BoxDecoration(
      gradient: headerGradient,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 8, 28),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(t(_titles[_tab]), style: headerTitleStyle)),
                  const SizedBox(height: 4),
                  Text(t(_subtitles[_tab]), style: headerSubtitleStyle),
                ],
              ),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: t('Mehr'),
              icon: const Icon(Icons.more_vert, color: onHeader),
              onSelected: (f) => f(),
              itemBuilder: (_) => [
                PopupMenuItem(value: _export, child: Text(t('Sicherung exportieren'))),
                PopupMenuItem(value: _restore, child: Text(t('Sicherung wiederherstellen'))),
                PopupMenuItem(value: _language, child: Text(t('Schreibsprache'))),
                PopupMenuItem(value: _privacy, child: Text(t('Datenschutz'))),
                PopupMenuItem(value: _credits, child: Text(t('Credits'))),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final lang = state.writingLang;
    final german = lang == 'de';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // helle Statusleiste auf dem dunklen Kopf
      child: Scaffold(
        body: Column(
          children: [
            _header(),
            if (state.error != null)
              MaterialBanner(
                backgroundColor: errorBackground,
                content: Text(t(state.error!)),
                actions: [
                  TextButton(onPressed: state.clearError, child: Text(t('Schließen'))),
                  TextButton(onPressed: () => state.retry?.call(), child: Text(t('Erneut versuchen'))),
                ],
              ),
            Expanded(
              // IndexedStack hält Suchen und Eingaben, wenn man den Tab wechselt.
              child: IndexedStack(
                index: _tab,
                children: [
                  WriteTab(state),
                  DiscoverTab(state),
                  LinesTab(state),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    // Schlüssel pro Sprache: beim Umschalten neu aufbauen, damit die gewählte Suchart passt.
                    children: [RhymePanel(key: ValueKey('sound-$lang'), kinds: soundKindsFor(lang), german: german)],
                  ),
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      RhymePanel(key: ValueKey('meaning-$lang'), kinds: meaningKindsFor(lang), german: german),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        // Schwebende, abgerundete Navigation
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(28)),
                boxShadow: softShadow,
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(28)),
                child: NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  destinations: [
                    NavigationDestination(icon: const Icon(Icons.edit_note), label: t('Schreiben')),
                    NavigationDestination(icon: const Icon(Icons.travel_explore), label: t('Entdecken')),
                    NavigationDestination(icon: const Icon(Icons.format_quote), label: t('Zeilen')),
                    NavigationDestination(icon: const Icon(Icons.music_note_outlined), label: t('Reime')),
                    NavigationDestination(icon: const Icon(Icons.auto_awesome_outlined), label: t('Synonyme')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
