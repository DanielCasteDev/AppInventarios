import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/backend/api_requests/capture_save_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Business rejection never counts as saved, including HTTP 200', () {
    for (final key in ['success', 'Success']) {
      expect(captureSaveSucceeded(ApiCallResponse({key: false}, {}, 200)), isFalse);
      expect(captureSaveSucceeded(ApiCallResponse({key: true}, {}, 400)), isFalse);
    }
  });

  testWidgets('HTTP 400 displays the API Descripcion', (tester) async {
    const message = 'El lote A no tiene existencia en la ubicación U1.';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showCaptureSaveError(context,
          const ApiCallResponse({'Success': false, 'Descripcion': message}, {}, 400)),
        child: const Text('Guardar')),
    ))));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text(message), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
  });
}
