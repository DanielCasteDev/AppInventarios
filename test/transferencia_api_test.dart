import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:astroled_ofc/backend/api_requests/api_calls.dart';
import 'package:astroled_ofc/traslados/transferencia_data.dart';

void main() {
  test('Eliminar captura conserva la linea indicada del producto',
      () async {
    final bodies = <Map<String, dynamic>>[];
    await http.runWithClient(() async {
      for (final linea in [0, 7]) {
        await EliminarArticuloCall().call(
          docCode: '133',
          codigoArticulo: 'Q21039-BK',
          linea: linea,
        );
      }
    }, () => MockClient((request) async {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response('{"Success":true}', 200);
    }));
    expect(bodies.map((body) => body['linea']).toList(), [0, 7]);
  });

  test('Detecta ambas modalidades y adapta Valores sin cambiar códigos', () {
    expect(esTransferenciaDirecta({'TransferenciaDirecta': true}), isTrue);
    expect(esTransferenciaDirecta({'baseType': '-1', 'baseEntry': 0}), isTrue);
    expect(esTransferenciaDirecta({'BaseType': '1250000001', 'BaseEntry': 12}),
        isFalse);
    expect(
        transferenciaJson({
          'Valores': [
            {'UbicacionO': '01-A-a'}
          ]
        }),
        {
          'valores': [
            {'ubicacionO': '01-A-a'}
          ]
        });
  });

  test(
      'Directa crea cabecera sin base y captura sin línea ni ubicaciones vacías',
      () async {
    final requests = <http.Request>[];
    await http.runWithClient(() async {
      await TransferenciaDirectaCall().call(
          usuario: '12',
          fecha: '2026-10-27',
          almacenO: '01',
          almacenD: '01',
          comentarios: 'Movimiento');
      await GuardarArticuloCall().call(
          docCode: '300',
          tipoDocumento: '3',
          codigoArticulo: 'ART-001',
          codigoBarras: '750000000001',
          cantidad: 2,
          unidad: 0,
          linea: null,
          ubicacionO: null,
          ubicacionD: null,
          usuario: '12');
      await ProcesarTransferenciaCall().call('300');
    },
        () => MockClient((request) async {
              requests.add(request);
              return http.Response(
                  '{"Success":true,"DocumentoInterno":"300"}', 200);
            }));
    expect(requests.length, 3);
    expect(requests.first.method, 'POST');
    expect(requests.first.url.path, endsWith('/TransferenciaDirecta'));
    expect(jsonDecode(requests.first.body), {
      'usuario': '12',
      'fecha': '2026-10-27',
      'almacenO': '01',
      'almacenD': '01',
      'comentarios': 'Movimiento'
    });
    final capture = jsonDecode(requests[1].body) as Map;
    expect(capture['docCode'], '300');
    expect(capture['unidad'], 0);
    expect(capture.containsKey('linea'), isFalse);
    expect(capture.containsKey('ubicacionO'), isFalse);
    expect(capture.containsKey('ubicacionD'), isFalse);
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, endsWith('/Procesar/300'));
    expect(requests.last.body, isEmpty);
  });
}
