import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astroled_ofc/app_state.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/custom_code/document_partner_header.dart';
import 'package:astroled_ofc/custom_code/quantity_display.dart';

void main() {
  test('Quantities omit unnecessary decimals without rounding fractions', () {
    for (final value in [10, 10.0, '10.000']) {
      expect(quantityDisplay(value), '10');
    }
    expect(quantityDisplay(0.0), '0');
    expect(quantityDisplay('12.3400'), '12.34');
    expect(quantityDisplay('0.000001'), '0.000001');
    expect(quantityDisplay('-2.50'), '-2.5');
    expect(quantityDisplay(null), '');
    expect(quantityDisplay('—'), '—');
  });

  testWidgets('Partner stays tied to document and user, with code fallback', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FFAppState.reset();
    await FFAppState().initializePersistedState();
    FFAppState().idUsuario = '7';
    await http.runWithClient(() async {
      await DocumentosAbiertosCall().call(tipo: 2, usuario: '7');
    }, () => MockClient((_) async => http.Response(jsonEncode([
      {'code': 42, 'socio': 'C00015', 'nombreSocio': 'Cliente de ejemplo'},
      {'code': 43, 'socio': 'C00016', 'nombreSocio': '  '},
    ]), 200)));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [const DocumentPartnerHeader(docInterno: '42')]))));
    expect(find.text('Cliente: Cliente de ejemplo'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [const DocumentPartnerHeader(docInterno: '43')]))));
    expect(find.text('Cliente: C00016'), findsOneWidget);
    expect(find.text('Cliente: Cliente de ejemplo'), findsNothing);
    FFAppState().guardarSocioDocumento('44', 'Proveedor de ejemplo', 'P1', 1);
    expect(FFAppState().socioDocumento('44'), 'Proveedor: Proveedor de ejemplo');
    FFAppState().idUsuario = '8';
    expect(FFAppState().socioDocumento('42'), isEmpty);
  });
}
