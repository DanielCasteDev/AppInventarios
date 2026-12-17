import '/backend/api_requests/api_calls.dart';

String entradaLocation(dynamic body, String almacen) {
  final rows = body is List ? body : (body is Map ? body['valores'] : null);
  if (rows is List) {
    for (final row in rows) {
      if (row is Map && row['almacen']?.toString() == almacen) {
        return row['ubicacionD']?.toString() ?? '';
      }
    }
  }
  return '';
}

Future<String> loadEntradaLocation(String? docCode, String almacen) async {
  final response = await WSInventariosGroup.articulosPendientesCall.call(docCode: docCode);
  if (!response.succeeded || (response.jsonBody is Map && response.jsonBody['error'] == true)) {
    throw StateError('No se pudo consultar la ubicación de la entrada.');
  }
  return entradaLocation(response.jsonBody, almacen);
}
