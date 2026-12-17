import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astroled_ofc/custom_code/swipe_delete_document.dart';

void main() {
  testWidgets('Right swipe reveals trash; only tapping requests deletion', (tester) async {
    var deletions = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SwipeDeleteDocument(
      onDelete: () => deletions++,
      child: Container(height: 160, color: Colors.white, child: const Center(child: Text('Documento 42'))),
    ))));
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    await tester.drag(find.text('Documento 42'), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(deletions, 0);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline));
    expect(deletions, 1);
    await tester.drag(find.text('Documento 42'), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('Processing blocks trash and capture actions', (tester) async {
    var actions = 0;
    Widget page(bool busy) => MaterialApp(home: Scaffold(body: SwipeDeleteDocument(
      busy: busy, onDelete: () => actions++,
      child: SizedBox(height: 160, child: Center(child: TextButton(
        onPressed: () => actions++, child: const Text('Capturar')))),
    )));
    await tester.pumpWidget(page(false));
    await tester.drag(find.text('Capturar'), const Offset(120, 0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(true));
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Capturar'), warnIfMissed: false);
    expect(actions, 0);
  });
}
