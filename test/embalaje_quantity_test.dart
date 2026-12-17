import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/detalle_paquete/detalle_paquete_widget.dart';

ApiCallResponse ok(dynamic valores) =>
    ApiCallResponse({'success': true, 'valores': valores}, {}, 200);

class Disponibles extends ArticulosDisponiblesEmbalajeCall {
  int calls = 0;
  @override
  Future<ApiCallResponse> call({String? docCode = ''}) async {
    calls++;
    return ok([]);
  }
}

class Contenido extends ContenidoPaqueteCall {
  int calls = 0;
  double quantity = 10;
  @override
  Future<ApiCallResponse> call({String? docCode = '', int? packageNum}) async {
    calls++;
    return ok([
      {'itemCode': 'PRODUCTO-1', 'cantidad': quantity, 'codeLinea': 7},
    ]);
  }
}

class Quitar extends QuitarCantidadPaqueteCall {
  Quitar(this.contenido);
  final Contenido contenido;
  double? removed;
  @override
  Future<ApiCallResponse> call({String? docCode = '', int? packageNum,
      String? itemCode = '', dynamic cantidad = 0.0}) async {
    removed = (cantidad as num).toDouble();
    contenido.quantity -= removed!;
    return ok([]);
  }
}

class Eliminar extends EliminarArticuloPaqueteCall {
  int calls = 0;
  @override
  Future<ApiCallResponse> call({String? docCode = '', int? packageNum,
      int? codeLinea}) async {
    calls++;
    return ok([]);
  }
}

void main() {
  testWidgets('permite editar y devolver una cantidad parcial del paquete',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final oldDisponibles = WSInventariosGroup.articulosDisponiblesEmbalajeCall;
    final oldContenido = WSInventariosGroup.contenidoPaqueteCall;
    final oldQuitar = WSInventariosGroup.quitarCantidadPaqueteCall;
    final oldEliminar = WSInventariosGroup.eliminarArticuloPaqueteCall;
    final disponibles = Disponibles();
    final contenido = Contenido();
    final quitar = Quitar(contenido);
    final eliminar = Eliminar();
    WSInventariosGroup.articulosDisponiblesEmbalajeCall = disponibles;
    WSInventariosGroup.contenidoPaqueteCall = contenido;
    WSInventariosGroup.quitarCantidadPaqueteCall = quitar;
    WSInventariosGroup.eliminarArticuloPaqueteCall = eliminar;
    addTearDown(() {
      WSInventariosGroup.articulosDisponiblesEmbalajeCall = oldDisponibles;
      WSInventariosGroup.contenidoPaqueteCall = oldContenido;
      WSInventariosGroup.quitarCantidadPaqueteCall = oldQuitar;
      WSInventariosGroup.eliminarArticuloPaqueteCall = oldEliminar;
    });
    await tester.pumpWidget(const MaterialApp(home: DetallePaqueteWidget(
      docEntry: 1, docInterno: 'TEST-EMBALAJE', numeroPaquete: 1,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PRODUCTO-1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '3');
    await tester.pumpAndSettle();
    expect(disponibles.calls, 1);
    expect(contenido.calls, 1);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();
    expect(quitar.removed, 3);
    expect(eliminar.calls, 0);
    expect(contenido.calls, 2);
    expect(find.text('7'), findsOneWidget);

    await tester.tap(find.text('PRODUCTO-1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '8');
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();
    expect(find.text('La cantidad supera lo que contiene el paquete.'), findsOneWidget);
    expect(quitar.removed, 3);
    expect(eliminar.calls, 0);
    expect(tester.takeException(), isNull);
  });
}
