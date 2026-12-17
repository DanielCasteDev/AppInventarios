import 'package:flutter_test/flutter_test.dart';
import 'package:astroled_ofc/custom_code/entrada_location.dart';

void main() {
  test('Uses the configured location for the line warehouse verbatim', () {
    final rows = [
      {'almacen': '01', 'ubicacionD': '01-REC'},
      {'almacen': '02', 'ubicacionD': '02-REC '},
    ];
    expect(entradaLocation(rows, '02'), '02-REC ');
    expect(entradaLocation({'valores': rows}, '01'), '01-REC');
  });
  test('Missing configuration never reuses another warehouse location', () {
    expect(entradaLocation([{'almacen': '01', 'ubicacionD': ''}], '01'), '');
    expect(entradaLocation([{'almacen': '01'}], '01'), '');
    expect(entradaLocation([{'almacen': '01', 'ubicacionD': 'REC'}], '02'), '');
  });
}
