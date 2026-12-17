import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/traslados/procesar_transferencia_button.dart';

class _Captured extends ObtenerArticulosCapturadosCall {
  @override
  Future<ApiCallResponse> call({String? docCode = ''}) async =>
      const ApiCallResponse({
        'Valores': [
          {'CodigoArticulo': 'ART', 'Cantidad': 1}
        ]
      }, {}, 200);
}

class _Process extends ProcesarTransferenciaCall {
  final result = Completer<ApiCallResponse>();
  int calls = 0;
  @override
  Future<ApiCallResponse> call(String docCode) {
    calls++;
    return result.future;
  }
}

void main() {
  for (final outcome in ['success', 'stock', 'timeout']) {
    testWidgets('Procesar: confirmación, bloqueo y resultado $outcome',
        (tester) async {
      final captured = WSInventariosGroup.obtenerArticulosCapturadosCall;
      final process = WSInventariosGroup.procesarTransferenciaCall;
      final mock = _Process();
      WSInventariosGroup.obtenerArticulosCapturadosCall = _Captured();
      WSInventariosGroup.procesarTransferenciaCall = mock;
      transferenciasProcesadas.clear();
      addTearDown(() {
        WSInventariosGroup.obtenerArticulosCapturadosCall = captured;
        WSInventariosGroup.procesarTransferenciaCall = process;
      });
      var refreshed = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ProcesarTransferenciaButton(
                  docCode: '300', onProcessed: () => refreshed = true))));
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(mock.calls, 0);
      await tester.tap(find.text('Confirmar y procesar'));
      await tester.pump();
      expect(mock.calls, 1);
      expect(
          tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
      if (outcome == 'success') {
        mock.result.complete(const ApiCallResponse(
            {'Success': true, 'SAPDocNum': 42, 'SAPDocEntry': 81}, {}, 200));
      } else if (outcome == 'stock') {
        mock.result.complete(const ApiCallResponse(
            {'Success': false, 'Descripcion': 'Existencia insuficiente'},
            {},
            200));
      } else {
        mock.result.complete(ApiCallResponse(null, {}, -1,
            exception: TimeoutException('timeout')));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      if (outcome == 'success') {
        expect(find.textContaining('Folio SAP: 42'), findsOneWidget);
        expect(transferenciasProcesadas['300']?['SAPDocEntry'], '81');
      } else {
        expect(refreshed, isFalse);
        expect(transferenciasProcesadas, isEmpty);
        expect(
            find.textContaining(outcome == 'stock'
                ? 'Existencia insuficiente'
                : 'Verifica SAP'),
            findsOneWidget);
      }
      await tester.tap(find.text('Aceptar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(refreshed, outcome == 'success');
      expect(mock.calls, 1);
    });
  }
}
