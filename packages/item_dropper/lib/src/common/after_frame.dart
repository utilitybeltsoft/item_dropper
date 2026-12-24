import 'package:flutter/widgets.dart';

/// Runs work after layout only if its owner/session is still active.
///
/// The predicate is evaluated when the frame ends, so callers must read live
/// lifecycle state rather than capture a mounted boolean before scheduling.
/// Include a captured request generation in the predicate when newer work
/// supersedes this request. This does not request a new frame.
void afterFrame(bool Function() isActive, VoidCallback action) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (isActive()) action();
  });
}
