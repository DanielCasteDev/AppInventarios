import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astroled_ofc/app_state.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/principal/principal_widget.dart';

class _Documents extends DocumentosAbiertosCall {
  _Documents(this.direct);
  final bool direct;
  @override
  Future<ApiCallResponse> call({int? tipo, String? usuario = ''}) async =>
      ApiCallResponse({'Valores': [{
        'Code': '300', 'BaseEntry': direct ? 0 : 45,
        'BaseType': direct ? '-1' : '1250000001',
        'TransferenciaDirecta': direct, 'AlmacenO': '01', 'AlmacenD': '02',
        'Fecha': '2026-10-27', 'Socio': '',
      }]}, {}, 200);
}

void main() {
  for (final direct in [true, false]) {
    testWidgets('Principal reabre modalidad directa=$direct', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({'ff_modulosUsuario': 'TRA'});
      FFAppState.reset();
      await FFAppState().initializePersistedState();
      FFAppState().TipoDoc = 3;
      final original = WSInventariosGroup.documentosAbiertosCall;
      WSInventariosGroup.documentosAbiertosCall = _Documents(direct);
      addTearDown(() => WSInventariosGroup.documentosAbiertosCall = original);
      Map<String, String>? params;
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => const PrincipalWidget()),
        GoRoute(path: '/captura', name: 'CapturaTraslado', builder: (_, state) {
          params = state.uri.queryParameters;
          return const Scaffold(body: Text('Reabierto'));
        }),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ChangeNotifierProvider.value(value: FFAppState(),
        child: MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Procesar transferencia en SAP'), findsNothing);
      await tester.ensureVisible(find.text('Capturar'));
      await tester.tap(find.text('Capturar'));
      await tester.pumpAndSettle();
      expect(params?['docCode'], '300');
      expect(params?['transferenciaDirecta'], direct.toString());
      expect(params?['almacenO'], '01');
      expect(params?['almacenD'], '02');
      expect(params?['docEntry'], direct ? '0' : '45');
      expect(tester.takeException(), isNull);
    });
  }
}
