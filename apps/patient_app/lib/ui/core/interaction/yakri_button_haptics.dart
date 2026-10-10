import 'dart:async';

import 'package:flutter/services.dart';

/// Feedback for explicit button activation, matching the home navigation dock.
abstract final class YakriButtonHaptics {
  static void activate() => unawaited(HapticFeedback.selectionClick());

  static VoidCallback? tap(VoidCallback? callback) => callback == null
      ? null
      : () {
          activate();
          callback();
        };

  static ValueChanged<T>? selection<T>(ValueChanged<T>? callback) => callback == null
      ? null
      : (value) {
          activate();
          callback(value);
        };
}
