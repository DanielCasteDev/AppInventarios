/// Formats quantities for display without rounding or changing API values.
String quantityDisplay(dynamic value) {
  if (value == null) return '';
  final text = value.toString().trim();
  if (!RegExp(r'^-?\d+\.\d+$').hasMatch(text)) return text;
  return text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
