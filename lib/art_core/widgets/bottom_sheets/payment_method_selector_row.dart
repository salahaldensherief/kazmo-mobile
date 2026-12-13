import 'package:flutter/material.dart';

import '../controls/kazmo_segmented_control.dart';

/// Shared selector for the available manual transfer methods.
///
/// It renders the canonical `KazmoSegmentedControl` so every transfer surface
/// shares one selector; availability and selection stay with the caller.
class PaymentMethodSelectorRow extends StatelessWidget {
  static const String vodafoneCashMethod = 'Vodafone Cash';
  static const String instaPayMethod = 'InstaPay';

  final bool hasVodafoneCash;
  final bool hasInstaPay;
  final String selectedMethod;
  final ValueChanged<String> onSelectMethod;

  const PaymentMethodSelectorRow({
    super.key,
    required this.hasVodafoneCash,
    required this.hasInstaPay,
    required this.selectedMethod,
    required this.onSelectMethod,
  });

  @override
  Widget build(BuildContext context) {
    final configured = <String>[
      if (hasVodafoneCash) vodafoneCashMethod,
      if (hasInstaPay) instaPayMethod,
    ];
    if (configured.isEmpty) return const SizedBox.shrink();
    final selectedIsConfigured = configured.contains(selectedMethod);
    if (configured.length < 2 && selectedIsConfigured) {
      return const SizedBox.shrink();
    }
    final methods = configured.length >= 2
        ? configured
        : const [vodafoneCashMethod, instaPayMethod];
    final selectedIndex = methods.indexOf(selectedMethod);

    return KazmoSegmentedControl(
      labels: methods,
      selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
      onChanged: (index) => onSelectMethod(methods[index]),
    );
  }
}
