final _word = RegExp(r'\S+');
final _letterOrNumber = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Take one letter or number from each of the first two usable name parts.
String avatarInitials(String name) {
  final initials = _word
      .allMatches(name)
      .map((part) => _letterOrNumber.stringMatch(part[0] ?? ''))
      .whereType<String>()
      .take(2)
      .join();
  return initials.isEmpty ? 'K' : initials.toUpperCase();
}
