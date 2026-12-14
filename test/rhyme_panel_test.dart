import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrapary/ui/widgets/rhyme_panel.dart';

void main() {
  testWidgets('search shows a result state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ListView(children: const [RhymePanel()])),
      ),
    );
    await tester.enterText(find.byType(TextField), 'heart');
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.textContaining('connection'), findsOneWidget);
  });
}
