import 'package:flutter_test/flutter_test.dart';
import 'package:astroled_ofc/custom_code/order_search.dart';

void main() {
  final rows = [
    {'docNum': 1209, 'docEntry': 7, 'cardName': 'Proveedor Norte', 'cardCode': 'P01', 'almacen': 'Principal'},
    {'docNum': 4300, 'docEntry': 8, 'cardName': 'Cliente Sur'},
  ];
  test('Search matches visible order number and business partner while typing', () {
    for (final query in ['120', ' NORTE ', 'p01', 'principal', '7']) {
      expect(filterOrders({'valores': rows}, query), [rows.first]);
    }
    expect(filterOrders({'valores': rows}, 'sur'), [rows.last]);
    expect(filterOrders({'valores': rows}, 'missing'), isEmpty);
    expect(filterOrders({'valores': rows}, ''), rows);
  });
  test('Empty responses and alternate response casing are supported', () {
    expect(filterOrders({'Valores': rows}, '430'), [rows.last]);
    expect(filterOrders({'valores': []}, ''), isEmpty);
    expect(filterOrders(null, ''), isEmpty);
  });
}
