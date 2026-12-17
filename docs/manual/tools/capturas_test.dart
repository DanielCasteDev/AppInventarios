// Renderiza los widgets originales con datos ficticios; no accede al servidor.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as font_base;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astroled_ofc/app_state.dart';
import 'package:astroled_ofc/index.dart';
import 'package:astroled_ofc/login/server_config_dialog.dart';
import 'package:astroled_ofc/backend/api_requests/server_config.dart';
import 'package:astroled_ofc/traslados/captura_traslado_widget.dart';

final item = <String,dynamic>{
  'lineNum': 0, 'LineNum': 0, 'itemCode': 'LED-001', 'ItemCode': 'LED-001',
  'itemName': 'Luminaria LED 18 W', 'ItemName': 'Luminaria LED 18 W',
  'codigoArticulo': 'LED-001', 'nombre': 'Luminaria LED 18 W',
  'cantidad': 10, 'cantidadPendiente': 10, 'CantidadPendiente': 10,
  'CantidadCapturada': 0, 'ExistenciaReferencia': 10,
  'almacen': '01', 'Almacen': '01', 'almacenO': '01', 'almacenD': '02',
  'ubicacionO': 'A-01', 'ubicacionD': 'B-01', 'Ubicacion': 'A-01',
  'lote': 'LOTE-DEMO', 'linea': 0, 'precio': 120.0, 'unidad':1,
  'codigoBarras': '7500000000010', 'CodigoBarras': '7500000000010',
};
final order = <String,dynamic>{'docNum': 1001, 'docEntry': 101,
  'cardCode': 'P-DEMO', 'cardName': 'Proveedor de ejemplo',
  'docDate': '2026-11-19', 'docTotal': 1200.0, 'almacen': '01'};
class ManualFontManifest implements AssetManifest {
  @override
  List<String> listAssets() => Directory('docs/manual/tools/fonts').listSync().map((f)=>f.path.replaceAll('\\','/')).toList();
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}
Future<http.Response> respond(http.Request r) async {
  final p = r.url.path;
  dynamic data = {'success': true, 'error': false, 'valores': []};
  if (p.contains('DocumentosAbiertos')) {
    data = [{'Code':'5001','code':'5001','BaseEntry':101,'DocNum':1001,
      'Referencia':'1001','Fecha':'2026-11-19','fecha':'2026-11-19','CardName':'Proveedor de ejemplo','cardName':'Proveedor de ejemplo','socio':'Proveedor de ejemplo',
      'AlmacenO':'01','AlmacenD':'02'}];
  } else if (p.contains('ArticulosPendientes')) {
    data = {'valores':[item]};
  } else if (p.contains('ObtenerArticulosCapturados') || p.contains('/ObtenerArticulos/')) {
    data = {'valores':[{...item,'Cantidad':10,'CodigoArticulo':'LED-001','Linea':0}]};
  } else if (p.contains('OrdenesCompra')) {
    data = {'success':true,'valores':[order]};
  } else if (p.contains('OrdenesVenta')) {
    data = {'success':true,'valores':[{...order,'cardCode':'C-DEMO','cardName':'Cliente de ejemplo'}]};
  } else if (p.contains('ObtenerDetalleOrden')) {
    data = {...order,'lote':'LOTE-DEMO','aduana':'Ejemplo','pedimento':'DEMO-001','lineas':[item]};
  } else if (p.contains('LeerCodigoBarra')) {
    data = {'success':true,'valores':{...item,'LoteSugerido':'LOTE-DEMO','CantidadDisponibleLote':20,'AlmacenLoteSugerido':'01'}};
  } else if (p.contains('/Conteos/')) {
    data = [{'BaseEntry':101,'DocNum':1001,'Almacen':'01','Fecha':'2026-11-19','Referencia':'Conteo de ejemplo'}];
  } else if (p.contains('SolicitudesTraslado')) {
    data = {'success':true,'valores':[{'docEntry':101,'docNum':1001,'docDate':'2026-11-19','cardName':'Solicitud de ejemplo','almacenO':'01','almacenD':'02'}]};
  } else if (p.contains('ObtenerUbicaciones')) {
    data = {'valores':[{'binCode':'A-01','ubicacion':'A-01','almacen':'01'}]};
  } else if (p.contains('/Embalaje/Paquetes/') || p.contains('DetallePaquetes')) {
    data = {'success':true,'valores':[{'packageNum':1,'tipoPaquete':'Caja','articulos':1,'pesoTotal':2.0,'pesoMaximo':12.0}]};
  } else if (p.contains('ArticulosDisponibles')) {
    data = {'success':true,'valores':[{...item,'disponible':10,'cantidadDisponible':10,'cantidadCapturada':10,'cantidadAsignada':0}]};
  } else if (p.contains('ContenidoPaquete')) {
    data = {'success':true,'valores':{'articulos':[],'pesoTotal':0.0,'pesoMaximo':12.0}};
  }
  return http.Response(jsonEncode(data),200,headers:{'content-type':'application/json; charset=utf-8'});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Capturas para manual de usuario', (tester) async {
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    GoogleFonts.config.allowRuntimeFetching = false;
    font_base.assetManifest = ManualFontManifest();
    tester.binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (message) async {
      final key = utf8.decode(message!.buffer.asUint8List());
      final file = File(key.startsWith('docs/manual/tools/fonts/') ? key : 'build/unit_test_assets/$key');
      return file.existsSync() ? ByteData.sublistView(file.readAsBytesSync()) : null;
    });
    SharedPreferences.setMockInitialValues({'ff_modulosUsuario':'ENT,SAL,TRA,CON',
      'ff_nombreEmpleado':'Operador','ff_idUsuario':'12'});
    FFAppState.reset();
    await FFAppState().initializePersistedState();
    await ServerConfig.save('https://servidor.ejemplo.com/api');
    // A legible local font is used by the screenshot renderer.
    for (final family in ['Ahem', 'Roboto', 'Inter', 'Readex Pro']) {
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File('C:/Windows/Fonts/arial.ttf').readAsBytesSync())));
      await loader.load();
    }
    for (final entry in jsonDecode(File('build/unit_test_assets/FontManifest.json').readAsStringSync())) {
      final loader = FontLoader(entry['family']);
      for (final font in entry['fonts']) {
        loader.addFont(Future.value(ByteData.sublistView(File('build/unit_test_assets/${font['asset']}').readAsBytesSync())));
      }
      await loader.load();
    }
    final boundaryKey = GlobalKey();
    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      await tester.runAsync(() async { await GoogleFonts.pendingFonts(); });
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        final file = File('docs/manual/capturas/$name.png');
        file.parent.createSync(recursive:true);
        file.writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
      });
    }
    Future<void> page(Widget widget, String name, {int type = 1}) async {
      await tester.pumpWidget(const SizedBox.shrink());
      FFAppState().TipoDoc = type;
      await tester.pumpWidget(ChangeNotifierProvider.value(value: FFAppState(),
        child: RepaintBoundary(key: boundaryKey, child: MaterialApp(
          debugShowCheckedModeBanner:false, theme:ThemeData(fontFamily:'Roboto'),home:widget))));
      await shot(name);
    }
    await http.runWithClient(() async {
      await page(const LoginWidget(),'01_acceso');
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await shot('02_servidor');
      await page(const PrincipalWidget(),'03_inicio');
      await page(const EntradaMercanciasWidget(),'04_entrada');
      await tester.tap(find.text('Usar').first);
      await shot('05_entrada_seleccionada');
      await page(const CapturaEntradaWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'06_pendientes');
      await page(const CapturaArticulosWidget(docEntry:101,docInterno:'5001',docNum:'1001',itemCode:'LED-001',nombreArticulo:'Luminaria LED 18 W',cantidad:'10',almacen:'01',precio:120,fecha:'2026-11-19',fromButton:true,linea:'0',ubicacion:'A-01',codigoBarras:'7500000000010'),'07_captura');
      final barcode = find.byWidgetPredicate((w) => w is EditableText && w.onEditingComplete != null);
      await tester.enterText(barcode,'7500000000010');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last,'10');
      FocusManager.instance.primaryFocus?.unfocus();
      await shot('07_captura');
      await page(const ArticulosCapturadosWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'08_capturados');
      await page(const SalidaMercanciasWidget(),'09_salida',type:2);
      await page(const CapturaEntradaWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'10_salida_pendientes',type:2);
      await page(const ListaEmbalajeWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'11_embalaje',type:2);
      await page(const TipoPaqueteWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'12_tipo_paquete',type:2);
      await page(const DetallePaqueteWidget(docEntry:101,docInterno:'5001',docNum:'1001',numeroPaquete:1),'19_detalle_paquete',type:2);
      await page(const TrasladosWidget(),'13_traslados',type:3);
      await tester.tap(find.text('Crear transferencia').first);
      await shot('14_traslado_directo');
      await page(const CapturaTrasladoWidget(docCode:'5001',docEntry:101,docNum:'1001'),'15_traslado_pendientes',type:3);
      await tester.tap(find.byIcon(Icons.add_circle_outline_outlined).first);
      await shot('16_traslado_articulo');
      await page(const NuevoConteoWidget(),'17_conteo',type:4);
      await page(const CapturaEntradaWidget(docEntry:101,docInterno:'5001',docNum:'1001'),'18_conteo_pendientes',type:4);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }, () => MockClient(respond));
  });
}
