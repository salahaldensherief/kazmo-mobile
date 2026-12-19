import 'package:flutter/material.dart';

extension SpacingExtension on num {
  /// Creates a vertical space
  Widget get verticalSpace => SizedBox(height: toDouble());

  /// Creates a horizontal space
  Widget get horizontalSpace => SizedBox(width: toDouble());
}
