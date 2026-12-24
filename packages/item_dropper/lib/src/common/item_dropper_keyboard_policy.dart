import 'package:flutter/foundation.dart';

/// Immediate typing by default for desktop targets, including desktop web.
/// Touch targets start browse-only; explicit widget settings override this.
bool get defaultItemDropperShowKeyboard => switch (defaultTargetPlatform) {
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => true,
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => false,
};
