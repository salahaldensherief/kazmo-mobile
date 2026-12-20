import 'dart:io';

/// Checks KAZMO design-token compliance across `lib/**/*.dart` (skipping
/// `lib/art_core/theme/`).
///
/// Usage:
///   dart run tool/check_design_tokens.dart
///   dart run tool/check_design_tokens.dart --baseline tool/design_token_baseline.txt
///   dart run tool/check_design_tokens.dart --write-baseline tool/design_token_baseline.txt
void main(List<String> args) {
  String? baselinePath;
  var writeBaseline = false;

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--baseline' && i + 1 < args.length) {
      baselinePath = args[++i];
    } else if (args[i] == '--write-baseline' && i + 1 < args.length) {
      baselinePath = args[++i];
      writeBaseline = true;
    }
  }

  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stderr.writeln('Error: run this script from the repository root.');
    exit(2);
  }

  final allowedRadii = {0, 4, 12, 16, 20, 24, 999};
  final allowedSpacing = {0, 4, 8, 12, 16, 20, 24, 32, 48};
  final allowedHex = {'0xff1877f2', '0xffe60000'};

  final rules = <String, int Function(String relPath, String content)>{
    'no-font-size-literal': (rel, text) =>
        RegExp(r'\bfontSize:\s*\d').allMatches(text).length,
    'role-only-type': (rel, text) {
      if (rel.endsWith('/app_text.dart') ||
          rel.endsWith('/price_widget.dart')) {
        return 0;
      }
      return RegExp(
        r'\bfontSize:\s*AppTypographyTokens\.',
      ).allMatches(text).length;
    },
    'weight-scale': (rel, text) => RegExp(
      r'FontWeight\.w(100|200|300|500|800|900)\b',
    ).allMatches(text).length,
    'no-hex': (rel, text) {
      var count = 0;
      for (final m in RegExp(r'Color\((0x[0-9A-Fa-f]{8})\)').allMatches(text)) {
        final hex = m.group(1)?.toLowerCase();
        if (hex != null && !allowedHex.contains(hex)) {
          count++;
        }
      }
      return count;
    },
    'radius-scale': (rel, text) {
      var count = 0;
      for (final m in RegExp(r'Radius\.circular\(\s*(\d+)').allMatches(text)) {
        final n = int.tryParse(m.group(1) ?? '');
        if (n != null && !allowedRadii.contains(n)) count++;
      }
      return count;
    },
    'spacing-scale': (rel, text) {
      var count = 0;
      final patterns = [
        RegExp(r'SizedBox\([^)]*\b(?:width|height):\s*(\d+)'),
        RegExp(r'\bgap:\s*(\d+)'),
      ];
      for (final re in patterns) {
        for (final m in re.allMatches(text)) {
          final n = int.tryParse(m.group(1) ?? '');
          if (n != null && !allowedSpacing.contains(n)) count++;
        }
      }
      return count;
    },
    'no-screenutil-tokens': (rel, text) =>
        RegExp(r'\b\d+\.(?:w|h|r|sp)\b').allMatches(text).length,
    'tracking-scale': (rel, text) {
      var count = 0;
      for (final m in RegExp(
        r'\bletterSpacing:\s*(-?\d+(?:\.\d+)?)',
      ).allMatches(text)) {
        final v = double.tryParse(m.group(1) ?? '');
        if (v != null && v != 0) count++;
      }
      return count;
    },
    'no-shadow-literal': (rel, text) =>
        RegExp(r'\bBoxShadow\(').allMatches(text).length,
    'no-text-height': (rel, text) =>
        RegExp(r'\bheight:\s*1\.\d').allMatches(text).length,
  };

  final current = <String, int>{};
  final files =
      libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final rel = file.path.replaceAll('\\', '/');
    if (rel.startsWith('lib/art_core/theme/')) continue;
    final text = file.readAsStringSync();
    for (final entry in rules.entries) {
      final count = entry.value(rel, text);
      if (count > 0) {
        current['${entry.key}\t$rel'] = count;
      }
    }
  }

  final sortedKeys = current.keys.toList()..sort();

  if (writeBaseline && baselinePath != null) {
    final out = StringBuffer();
    for (final k in sortedKeys) {
      out.writeln('$k\t${current[k]}');
    }
    File(baselinePath).writeAsStringSync(out.toString());
    final totals = <String, int>{};
    for (final k in sortedKeys) {
      final rule = k.split('\t').first;
      totals[rule] = (totals[rule] ?? 0) + (current[k] ?? 0);
    }
    stdout.writeln(
      'Wrote baseline ($baselinePath): ${sortedKeys.length} entries',
    );
    for (final e in totals.entries) {
      stdout.writeln('  ${e.key}: ${e.value}');
    }
    return;
  }

  if (baselinePath == null) {
    if (current.isEmpty) {
      stdout.writeln('Design token check passed: 0 violations.');
      return;
    }
    for (final k in sortedKeys) {
      stdout.writeln('$k\t${current[k]}');
    }
    stderr.writeln(
      'Design token check failed: ${current.length} file/rule violations.',
    );
    exit(1);
  }

  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('Error: baseline file not found: $baselinePath');
    exit(2);
  }

  final baseline = <String, int>{};
  for (final raw in baselineFile.readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final parts = line.split('\t');
    if (parts.length != 3) continue;
    final count = int.tryParse(parts[2]);
    if (count != null) {
      baseline['${parts[0]}\t${parts[1]}'] = count;
    }
  }

  final regressions = <String>[];
  final improvements = <String>[];
  final allKeys = {...baseline.keys, ...current.keys}.toList()..sort();

  for (final k in allKeys) {
    final oldCount = baseline[k] ?? 0;
    final newCount = current[k] ?? 0;
    if (newCount > oldCount) {
      regressions.add('$k: $oldCount -> $newCount (+${newCount - oldCount})');
    } else if (newCount < oldCount) {
      improvements.add('$k: $oldCount -> $newCount (-${oldCount - newCount})');
    }
  }

  if (improvements.isNotEmpty) {
    stdout.writeln('Baseline can be shrunk (${improvements.length} entries):');
    for (final s in improvements.take(20)) {
      stdout.writeln('  $s');
    }
  }

  if (regressions.isNotEmpty) {
    stderr.writeln('Design token regressions (${regressions.length} entries):');
    for (final s in regressions) {
      stderr.writeln('  $s');
    }
    exit(1);
  }

  stdout.writeln(
    'Design token check passed against baseline (${baseline.length} baseline entries).',
  );
}
