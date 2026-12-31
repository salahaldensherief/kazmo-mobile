import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/features/active_session/domain/entities/extension_availability.dart';

void main() {
  group('Mobile AppButton semantic success/danger variants', () {
    testWidgets(
      'success uses tokenColors.success and danger uses tokenColors.danger',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: Scaffold(
              body: Column(
                children: [
                  AppButton(
                    key: const ValueKey('mobile-approve'),
                    variant: AppButtonVariant.success,
                    content: const ButtonContent(label: 'Approve'),
                    behavior: ButtonBehavior.tap(onTap: () {}),
                  ),
                  AppButton(
                    key: const ValueKey('mobile-reject'),
                    variant: AppButtonVariant.danger,
                    content: const ButtonContent(label: 'Reject'),
                    behavior: ButtonBehavior.tap(onTap: () {}),
                  ),
                ],
              ),
            ),
          ),
        );
        final tokens = AppColorTokens.of(tester.element(find.byType(Scaffold)));
        final approveBox = tester.widget<Container>(
          find.descendant(
            of: find.byKey(const ValueKey('mobile-approve')),
            matching: find.byKey(const ValueKey('kazmo-button-visual')),
          ),
        );
        final rejectBox = tester.widget<Container>(
          find.descendant(
            of: find.byKey(const ValueKey('mobile-reject')),
            matching: find.byKey(const ValueKey('kazmo-button-visual')),
          ),
        );
        expect((approveBox.decoration as BoxDecoration).color, tokens.success);
        expect((rejectBox.decoration as BoxDecoration).color, tokens.danger);
      },
    );
  });

  group('Mobile ExtensionAvailability parsing', () {
    test('parses conflict response accurately', () {
      final avail = ExtensionAvailability.fromRpcJson({
        'available': false,
        'conflict_type': 'booking',
        'next_start_time': '16:00:00',
        'max_available_minutes': 15,
      });
      expect(avail.available, isFalse);
      expect(avail.conflictType, 'booking');
      expect(avail.nextStartTime, '16:00:00');
      expect(avail.maxAvailableMinutes, 15);
    });

    test('parses available response accurately', () {
      final avail = ExtensionAvailability.fromRpcJson({
        'available': true,
        'conflict_type': null,
        'next_start_time': null,
        'max_available_minutes': 60,
      });
      expect(avail.available, isTrue);
      expect(avail.conflictType, isNull);
      expect(avail.nextStartTime, isNull);
      expect(avail.maxAvailableMinutes, 60);
    });
  });
}
