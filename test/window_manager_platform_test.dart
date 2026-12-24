import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_dropper_demo/main.dart';

void main() {
  test('window manager is limited to native desktop platforms', () {
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.fuchsia,
    ]) {
      expect(supportsWindowManagerOnPlatform(platform, isWeb: false), isFalse);
    }

    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
    ]) {
      expect(supportsWindowManagerOnPlatform(platform, isWeb: false), isTrue);
      expect(supportsWindowManagerOnPlatform(platform, isWeb: true), isFalse);
    }
  });
}
