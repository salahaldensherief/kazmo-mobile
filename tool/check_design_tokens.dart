import 'dart:io';

/// Enforces the KAZMO design-token rules from `AGENTS.md` / `02-tokens.md`.
///
/// Usage:
///   dart run tool/check_design_tokens.dart
///   dart run tool/check_design_tokens.dart --baseline tool/design_token_baseline.txt
///   dart run tool/check_design_tokens.dart --write-baseline tool/design_token_baseline.txt
///
/// The baseline may only shrink. A file/rule with more violations than its
/// baseline fails the check; fewer prints a shrink line.
void main(List<String> args) {
  String? baselinePath;
  String? writeBaselinePath;
  if (args.length == 2 && args.first == '--baseline') {
    baselinePath = args.last;
  } else if (args.length == 2 && args.first == '--write-baseline') {
    writeBaselinePath = args.last;
  } else if (args.isNotEmpty) {
    stderr.writeln(
      'Usage: dart run tool/check_design_tokens.dart '
      '[--baseline <file> | --write-baseline <file>]',
    );
    exitCode = 64;
    return;
  }

  final current = <String, int>{};
  for (final entity in Directory(
    'lib',
  ).listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final path = entity.path.replaceAll('\\', '/');
    if (!path.endsWith('.dart')) continue;
    if (path.startsWith('lib/art_core/theme/')) continue;
    final counts = <String, int>{};
    for (final violation in _violations(path, entity.readAsStringSync())) {
      counts.update(violation, (value) => value + 1, ifAbsent: () => 1);
    }
    for (final entry in counts.entries) {
      current['${entry.key}\t$path'] = entry.value;
    }
  }

  if (writeBaselinePath != null) {
    final keys = current.keys.toList()..sort();
    final buffer = StringBuffer();
    for (final key in keys) {
      buffer.writeln('$key\t${current[key]}');
    }
    File(writeBaselinePath).writeAsStringSync(buffer.toString());
    stdout.writeln(
      'Wrote ${current.length} baseline entries to $writeBaselinePath',
    );
    return;
  }

  final baseline = <String, int>{};
  if (baselinePath != null) {
    final file = File(baselinePath);
    if (!file.existsSync()) {
      stderr.writeln('Baseline file not found: $baselinePath');
      exitCode = 66;
      return;
    }
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split('\t');
      if (parts.length != 3) {
        stderr.writeln('Malformed baseline line ${i + 1}: $line');
        exitCode = 65;
        return;
      }
      final count = int.tryParse(parts[2]);
      if (count == null) {
        stderr.writeln('Malformed baseline count on line ${i + 1}: $line');
        exitCode = 65;
        return;
      }
      baseline['${parts[0]}\t${parts[1]}'] = count;
    }
  }

  var failed = false;
  var newViolations = 0;
  final keys = {...current.keys, ...baseline.keys}.toList()..sort();
  for (final key in keys) {
    final count = current[key] ?? 0;
    final allowed = baseline[key] ?? 0;
    if (count > allowed) {
      final parts = key.split('\t');
      stdout.writeln(
        'FAIL ${parts[0]} ${parts[1]}: $count (baseline $allowed)',
      );
      newViolations += count - allowed;
      failed = true;
    } else if (count < allowed) {
      final parts = key.split('\t');
      stdout.writeln('Shrink ${parts[0]} ${parts[1]}: $allowed -> $count');
    }
  }
  if (failed) {
    stdout.writeln(
      'Design token violations increased by $newViolations. '
      'Lower the baseline only.',
    );
    exitCode = 1;
    return;
  }
  if (baselinePath == null && current.isNotEmpty) {
    stdout.writeln(
      'Design token check failed: ${current.values.fold<int>(0, (a, b) => a + b)} '
      'violations remain.',
    );
    exitCode = 1;
    return;
  }
  stdout.writeln('Design token check passed.');
}

const Set<num> _allowedRadius = {4, 12, 16, 20, 24, 999};
const Set<num> _allowedSpacing = {0, 4, 8, 12, 16, 20, 24, 32, 48};
const Set<String> _exemptHex = {'0xff1877f2', '0xffe60000'};

Iterable<String> _violations(String path, String source) sync* {
  final isRoleSourceExempt =
      path.endsWith('/app_text.dart') || path.endsWith('/price_widget.dart');

  yield* _matches(_noFontSizeLiteral, source, 'no-font-size-literal');
  if (!isRoleSourceExempt) {
    yield* _matches(_roleOnlyType, source, 'role-only-type');
  }
  yield* _matches(_weightScale, source, 'weight-scale');

  for (final match in _hexColor.allMatches(source)) {
    final literal = match.group(0)!;
    final hex = literal.substring(6, literal.length - 1).toLowerCase();
    if (!_exemptHex.contains(hex)) yield 'no-hex';
  }

  for (final match in _radiusCircular.allMatches(source)) {
    final value = num.tryParse(match.group(1) ?? '');
    if (value == null || !_allowedRadius.contains(value)) {
      yield 'radius-scale';
    }
  }

  for (final match in _edgeInsetsCall.allMatches(source)) {
    final arguments = match.group(1) ?? '';
    for (final part in arguments.split(',')) {
      final valueMatch = _bareNumber.firstMatch(part.trim());
      if (valueMatch == null) continue;
      final value = num.tryParse(valueMatch.group(1) ?? '');
      if (value == null || !_allowedSpacing.contains(value)) {
        yield 'spacing-scale';
      }
    }
  }
  for (final match in _sizedBoxDimension.allMatches(source)) {
    final value = num.tryParse(match.group(1) ?? '');
    if (value == null || !_allowedSpacing.contains(value)) {
      yield 'spacing-scale';
    }
  }
  for (final match in _gapLiteral.allMatches(source)) {
    final value = num.tryParse(match.group(1) ?? '');
    if (value == null || !_allowedSpacing.contains(value)) {
      yield 'spacing-scale';
    }
  }

  yield* _matches(_screenUtilToken, source, 'no-screenutil-tokens');

  for (final match in _letterSpacingLiteral.allMatches(source)) {
    final value = num.tryParse(match.group(1) ?? '');
    if (value != null && value != 0) yield 'tracking-scale';
  }

  yield* _matches(_boxShadowCall, source, 'no-shadow-literal');
  yield* _matches(_textStyleHeightLiteral, source, 'no-text-height');
}

Iterable<String> _matches(RegExp pattern, String source, String rule) sync* {
  for (final _ in pattern.allMatches(source)) {
    yield rule;
  }
}

final RegExp _noFontSizeLiteral = RegExp(r'\bfontSize:\s*\d');
final RegExp _roleOnlyType = RegExp(r'\bfontSize:\s*AppTypographyTokens\.');
final RegExp _weightScale = RegExp(
  r'FontWeight\.w(?:100|200|300|500|800|900)\b',
);
final RegExp _hexColor = RegExp(r'Color\(0x[0-9A-Fa-f]{8}\)');
final RegExp _radiusCircular = RegExp(r'Radius\.circular\(\s*(\d+(?:\.\d+)?)');
final RegExp _edgeInsetsCall = RegExp(
  r'\bEdgeInsets(?:Directional)?\.(?:all|symmetric|only|fromLTRB|fromSTEB)\(([^()]*)\)',
);
final RegExp _bareNumber = RegExp(r'^(?:[a-zA-Z]+\s*:\s*)?(-?\d+(?:\.\d+)?)$');
final RegExp _sizedBoxDimension = RegExp(
  r'\bSizedBox\(\s*(?:height|width)\s*:\s*(-?\d+(?:\.\d+)?)\s*[,)]',
);
final RegExp _gapLiteral = RegExp(r'\bgap\s*:\s*(-?\d+(?:\.\d+)?)\b');
final RegExp _screenUtilToken = RegExp(r'\d\.(?:w|h|r|sp)\b');
final RegExp _letterSpacingLiteral = RegExp(
  r'\bletterSpacing:\s*(-?\d+(?:\.\d+)?)',
);
final RegExp _boxShadowCall = RegExp(r'\bBoxShadow\(');
final RegExp _textStyleHeightLiteral = RegExp(r'\bheight:\s*1\.\d');
