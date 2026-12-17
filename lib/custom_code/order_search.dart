/// Filters the assigned orders by the values visible to the user.
List<dynamic> filterOrders(dynamic body, String search) {
  final rows = body is Map ? (body['valores'] ?? body['Valores']) : body;
  if (rows is! List) return [];
  final query = search.trim().toLowerCase();
  return rows.where((row) {
    if (row is! Map) return false;
    if (query.isEmpty) return true;
    const fields = {'docnum', 'docentry', 'cardname', 'cardcode', 'almacen'};
    return row.entries.any((entry) =>
        fields.contains(entry.key.toString().toLowerCase()) &&
        (entry.value?.toString() ?? '').toLowerCase().contains(query));
  }).toList();
}
