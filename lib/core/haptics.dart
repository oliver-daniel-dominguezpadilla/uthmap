import 'package:flutter/services.dart';

/// Uso declarado del aviso háptico. Se traduce a `AudioAttributes` en Android.
enum HapticUsage { touch, notification, alarm }

/// Puerto de vibración inyectable.
abstract interface class Haptics {
  Future<void> pulse({
    required HapticUsage usage,
    required int durationMs,
    int amplitude = 255,
  });
}

/// Implementación sobre el canal nativo `uthmap/haptics`.
///
/// Si el canal no está disponible (`MissingPluginException`) o falla
/// (`PlatformException`), delega en [fallback] o, en su defecto, en
/// `HapticFeedback` del framework. Nunca propaga esos errores.
class ChannelHaptics implements Haptics {
  const ChannelHaptics({
    MethodChannel channel = const MethodChannel('uthmap/haptics'),
    Future<void> Function(HapticUsage)? fallback,
    // El contrato fija los nombres públicos `channel`/`fallback`.
    // ignore: prefer_initializing_formals
  }) : _channel = channel,
       // ignore: prefer_initializing_formals
       _fallback = fallback;

  final MethodChannel _channel;
  final Future<void> Function(HapticUsage)? _fallback;

  @override
  Future<void> pulse({
    required HapticUsage usage,
    required int durationMs,
    int amplitude = 255,
  }) async {
    try {
      await _channel.invokeMethod<bool>('pulse', <String, Object>{
        'usage': usage.name,
        'durationMs': _clampInt(durationMs, 1, 1000),
        'amplitude': _clampInt(amplitude, 1, 255),
      });
    } on MissingPluginException {
      await _runFallback(usage);
    } on PlatformException {
      await _runFallback(usage);
    }
  }

  Future<void> _runFallback(HapticUsage usage) {
    final Future<void> Function(HapticUsage)? fallback = _fallback;
    if (fallback != null) {
      return fallback(usage);
    }
    return _defaultFallback(usage);
  }

  static Future<void> _defaultFallback(HapticUsage usage) {
    switch (usage) {
      case HapticUsage.touch:
        return HapticFeedback.lightImpact();
      case HapticUsage.notification:
        return HapticFeedback.mediumImpact();
      case HapticUsage.alarm:
        return HapticFeedback.heavyImpact();
    }
  }

  static int _clampInt(int value, int min, int max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }
}
