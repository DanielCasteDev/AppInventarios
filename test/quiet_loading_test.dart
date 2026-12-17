import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:astroled_ofc/app_state.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/backend/api_requests/api_load_state.dart';
import 'package:astroled_ofc/principal/principal_widget.dart';

class _Documents extends DocumentosAbiertosCall {
  final calls = <int?>[];
  @override
  Future<ApiCallResponse> call({int? tipo, String? usuario = ''}) async {
    calls.add(tipo);
    return const ApiCallResponse([], {}, 200);
  }
}

void main() {
  testWidgets('Initial queries show loading while refreshes preserve content', (tester) async {
    final state = apiLoadState(const AsyncSnapshot<ApiCallResponse>.waiting(),
        onRetry: () {}, fullScreen: true);
    await tester.pumpWidget(MaterialApp(home: state!));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.textContaining('Consultando'), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Cargando\u2026'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(apiLoadState(const AsyncSnapshot.withData(ConnectionState.waiting,
        ApiCallResponse([], {}, 200)), onRetry: () {}), isNull);
    expect(apiLoadState(const AsyncSnapshot.withData(ConnectionState.done,
        ApiCallResponse({'Success': false}, {}, 500)), onRetry: () {}), isNotNull);
  });

  testWidgets('Rebuilds and returning to a loaded tab reuse the query', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    FFAppState.reset();
    await FFAppState().initializePersistedState();
    FFAppState().TipoDoc = 1;
    final original = WSInventariosGroup.documentosAbiertosCall;
    final api = _Documents();
    WSInventariosGroup.documentosAbiertosCall = api;
    addTearDown(() => WSInventariosGroup.documentosAbiertosCall = original);
    await tester.pumpWidget(ChangeNotifierProvider.value(value: FFAppState(),
        child: const MaterialApp(home: PrincipalWidget())));
    await tester.pumpAndSettle();
    FFAppState().update(() {});
    await tester.pumpAndSettle();
    expect(api.calls, [1]);
    FFAppState().update(() => FFAppState().TipoDoc = 2);
    await tester.pumpAndSettle();
    expect(api.calls, [1, 2]);
    // Creation must invalidate the cached list even when navigation reuses
    // the existing principal route instead of popping its pushed child.
    await http.runWithClient(() async {
      await TransferenciaDirectaCall().call(usuario: '12', fecha: '2026-10-27',
          almacenO: '01', almacenD: '02', comentarios: '');
    }, () => MockClient((_) async => http.Response(
        '{"Success":true,"DocumentoInterno":"300"}', 200)));
    await tester.pumpAndSettle();
    expect(api.calls, [1, 2, 2]);
    FFAppState().update(() => FFAppState().TipoDoc = 1);
    await tester.pump();
    expect(find.text('No hay documentos abiertos'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(api.calls, [1, 2, 2, 1]);
    expect(tester.takeException(), isNull);
  });
}
