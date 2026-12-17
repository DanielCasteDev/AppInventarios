import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:astroled_ofc/app_state.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:astroled_ofc/detalle_orden/detalle_orden_widget.dart';
import 'package:astroled_ofc/detalle_orden_v/detalle_orden_v_widget.dart';

void main() {
  for (final venta in [false, true]) {
    testWidgets('Stock in warehouse is displayed for venta=$venta', (tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(home: venta
          ? const DetalleOrdenVWidget(docEntry: 123)
          : const DetalleOrdenWidget(docEntry: 123)));
        await tester.pumpAndSettle();
        expect(find.text('Stock en almacén'), findsOneWidget);
        expect(find.text('25'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => MockClient((request) async => http.Response(jsonEncode({
        'docNum': 123, 'docDate': '2026-12-02', 'cardName': 'Socio',
        'lineas': [{'itemCode': 'ART-001', 'descripcion': 'Artículo',
          'cantidad': 10, 'cantidadPendiente': 10, 'almacen': '01',
          'precio': 5, 'stockDisponible': 25}]
      }), 200)));
    });
  }
  for (final status in [200, 400, 404, 409, 500]) {
    test('DELETE uses code and current user without body: HTTP $status', () async {
      FFAppState.reset();
      final version = FFAppState().documentosAbiertosVersion;
      await http.runWithClient(() async {
        final result = await EliminarDocumentoAbiertoCall().call(code: '42', usuario: '7');
        expect(result.hasFailure, status != 200);
        expect(result.userMessage, contains('Mensaje del servidor'));
      }, () => MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, endsWith('/DocumentosAbiertos/42'));
        expect(request.url.queryParameters, {'usuario': '7'});
        expect(request.body, isEmpty);
        return http.Response(jsonEncode({'success': status == 200,
          'error': status != 200, 'descripcion': 'Mensaje del servidor'}), status);
      }));
      expect(FFAppState().documentosAbiertosVersion, version + (status == 200 ? 1 : 0));
    });
  }

  test('Framework validation includes title and field errors', () {
    const response = ApiCallResponse({'title': 'Datos inválidos', 'errors': {
      'usuario': ['Usuario requerido'], 'code': ['Código inválido']
    }}, {}, 400);
    expect(response.userMessage, 'Datos inválidos\nUsuario requerido\nCódigo inválido');
  });

  test('New capture uses new user and returns new internal identifier', () async {
    FFAppState.reset();
    await http.runWithClient(() async {
      await EliminarDocumentoAbiertoCall().call(code: '42', usuario: '7');
      final created = await DocumentoNuevoCall().call(
        documento: '2', usuario: '8', baseEntry: '123', baseType: '17', socio: 'C00015');
      expect(created.jsonBody['documentoInterno'], '99');
    }, () => MockClient((request) async {
      if (request.method == 'DELETE') return http.Response('{"success":true}', 200);
      final body = jsonDecode(request.body);
      expect(body['Usuario'], '8');
      expect(body['BaseEntry'], '123');
      expect(request.url.path, endsWith('/DocumentoNuevo'));
      return http.Response('{"success":true,"documentoInterno":"99"}', 200);
    }));
  });
}
