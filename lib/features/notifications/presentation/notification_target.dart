final _safeId = RegExp(r'^[a-zA-Z0-9_-]{1,128}$');
final _uuid = RegExp(
  r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b',
);

/// Prefer typed routing fields over a generic record ID or a UUID in the text.
String notificationTarget(
  Map<String, dynamic> data,
  List<String> keys, [
  String fallback = '',
]) {
  for (final key in keys) {
    final raw = data[key];
    if (raw is! String && raw is! int) continue;
    final id = raw.toString().trim();
    if (_safeId.hasMatch(id) &&
        !const {'null', 'undefined'}.contains(id.toLowerCase())) {
      return id;
    }
  }
  return _uuid.stringMatch(fallback) ?? '';
}
