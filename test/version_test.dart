import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper/item_dropper.dart' show itemDropperVersion;

void main() {
  test('the tester, package, and example share the displayed version', () {
    for (final path in [
      'pubspec.yaml',
      'packages/item_dropper/pubspec.yaml',
      'packages/item_dropper/example/pubspec.yaml',
    ]) {
      expect(
        File(path).readAsLinesSync(),
        contains('version: $itemDropperVersion'),
        reason: 'Check the ItemDropper version in $path',
      );
    }
  });
}
