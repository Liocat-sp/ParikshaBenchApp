import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android `FLAG_SECURE` and iOS screenshot/screen-capture hook bridge.
///
/// Host apps can wire:
/// - MethodChannel `pariksha_test_engine/security`:
///     - `enableFlagSecure` / `disableFlagSecure` (Android `WindowManager.LayoutParams.FLAG_SECURE`)
/// - EventChannel `pariksha_test_engine/security_events`:
///     - Emits `"screenshot"` on iOS `UIApplication.userDidTakeScreenshotNotification`
///     - Emits `"screen_capture_active"` / `"screen_capture_inactive"` on iOS
///       `UIScreen.capturedDidChangeNotification`
///
/// Gracefully no-ops when the host app does not register native handlers.
class PlatformSecurityGuard {
  PlatformSecurityGuard({
    this.onScreenshotDetected,
    this.onScreenCaptureChanged,
  });

  static const MethodChannel _methodChannel =
      MethodChannel('pariksha_test_engine/security');
  static const EventChannel _eventChannel =
      EventChannel('pariksha_test_engine/security_events');

  final VoidCallback? onScreenshotDetected;
  final ValueChanged<bool>? onScreenCaptureChanged;

  StreamSubscription<dynamic>? _subscription;

  Future<void> enable() async {
    try {
      await _methodChannel.invokeMethod<void>('enableFlagSecure');
    } on MissingPluginException {
      // Host app did not register Android FLAG_SECURE channel.
    } on PlatformException {
      // Ignore non-fatal platform refusal.
    }

    try {
      _subscription = _eventChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          switch (event?.toString()) {
            case 'screenshot':
              onScreenshotDetected?.call();
            case 'screen_capture_active':
              onScreenCaptureChanged?.call(true);
            case 'screen_capture_inactive':
              onScreenCaptureChanged?.call(false);
          }
        },
        onError: (_) {
          // Host app did not register iOS capture EventChannel.
        },
      );
    } on MissingPluginException {
      // Safe fallback.
    }
  }

  Future<void> disable() async {
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _methodChannel.invokeMethod<void>('disableFlagSecure');
    } on MissingPluginException {
      // No-op.
    } on PlatformException {
      // No-op.
    }
  }
}
