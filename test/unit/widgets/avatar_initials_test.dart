import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/widgets/avatar/avatar_initials.dart';

void main() {
  test('avatar skips decorations and punctuation-only words', () {
    expect(avatarInitials('Youssef (Time-Up)'), 'YT');
    expect(avatarInitials('  -- (Youssef) /  [7up] '), 'Y7');
    expect(avatarInitials('يوسف (محمد)'), 'يم');
    expect(avatarInitials('🎮  alice 🎮brown'), 'AB');
    expect(avatarInitials('--- ()'), 'K');
    expect(avatarInitials(''), 'K');
  });
}
