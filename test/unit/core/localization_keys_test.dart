import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all used translation keys exist in en and fr bundles', () {
    final projectRoot = Directory.current.path;
    final libDir = Directory('$projectRoot/lib');
    final usedKeys = <String>{};

    final trCall = RegExp(
      r'''(?:^|[^\w])tr\(\s*['"]([A-Za-z0-9_.-]+)['"]|context\.tr\(\s*['"]([A-Za-z0-9_.-]+)['"]''',
    );
    final trExtension = RegExp(r'''['"]([A-Za-z0-9_.-]+)['"]\.tr\(''');

    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      usedKeys
        ..addAll(
          trCall.allMatches(source).map(
            (m) => m.group(1) ?? m.group(2)!,
          ),
        )
        ..addAll(trExtension.allMatches(source).map((m) => m.group(1)!));
    }

    final enBundle = _flattenJson(
      jsonDecode(
            File('$projectRoot/assets/translations/en.json').readAsStringSync(),
          )
          as Map<String, dynamic>,
    );
    final frBundle = _flattenJson(
      jsonDecode(
            File('$projectRoot/assets/translations/fr.json').readAsStringSync(),
          )
          as Map<String, dynamic>,
    );

    final missingEn =
        usedKeys.where((key) => !enBundle.containsKey(key)).toList()..sort();
    final missingFr =
        usedKeys.where((key) => !frBundle.containsKey(key)).toList()..sort();
    final missingFrBundleKeys =
        enBundle.keys.where((key) => !frBundle.containsKey(key)).toList()
          ..sort();
    final missingEnBundleKeys =
        frBundle.keys.where((key) => !enBundle.containsKey(key)).toList()
          ..sort();

    expect(
      missingEn,
      isEmpty,
      reason: 'Missing EN translation keys: ${missingEn.join(', ')}',
    );
    expect(
      missingFr,
      isEmpty,
      reason: 'Missing FR translation keys: ${missingFr.join(', ')}',
    );
    expect(
      missingFrBundleKeys,
      isEmpty,
      reason: 'FR bundle is missing EN keys: ${missingFrBundleKeys.join(', ')}',
    );
    expect(
      missingEnBundleKeys,
      isEmpty,
      reason: 'EN bundle is missing FR keys: ${missingEnBundleKeys.join(', ')}',
    );
  });
}

Map<String, dynamic> _flattenJson(
  Map<String, dynamic> source, [
  String prefix = '',
]) {
  final flattened = <String, dynamic>{};

  source.forEach((key, value) {
    final dottedKey = prefix.isEmpty ? key : '$prefix.$key';
    if (value is Map<String, dynamic>) {
      flattened.addAll(_flattenJson(value, dottedKey));
    } else {
      flattened[dottedKey] = value;
    }
  });

  return flattened;
}
