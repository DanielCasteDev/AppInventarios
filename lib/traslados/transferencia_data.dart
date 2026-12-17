import '/conteos/conteo_data.dart';

bool transferenciaFlag(dynamic value) =>
    value == true ||
    ['true', '1', 'y', 'tyes'].contains(value?.toString().toLowerCase());

bool esTransferenciaDirecta(dynamic row) =>
    transferenciaFlag(conteoValue(row, ['TransferenciaDirecta'])) ||
    (conteoText(row, ['BaseType']) == '-1' &&
        conteoText(row, ['BaseEntry']) == '0');

// Adapt PascalCase responses for the existing capture widgets, keeping values.
dynamic transferenciaJson(dynamic value) {
  if (value is List) return value.map(transferenciaJson).toList();
  if (value is Map) {
    return value.map((key, item) {
      final name = key.toString();
      return MapEntry(
          name.isEmpty ? name : name[0].toLowerCase() + name.substring(1),
          transferenciaJson(item));
    });
  }
  return value;
}
