// Probe de `usage` de vibración en dispositivo real (T19b). No arregla nada: solo dispara y marca.
// Un test "verde" NO significa "vibra": el veredicto está en `dumpsys vibrator_manager`, no en Dart.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:uthmap/core/haptics.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('probe háptico por usage', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('probe'))),
      ),
    );

    // Sin fallback inyectado: si el canal no está registrado, cae en
    // `HapticFeedback` del framework y eso se ve en el `dumpsys` como
    // `reason: performHapticFeedback(...)`.
    const ChannelHaptics haptics = ChannelHaptics();

    const int durationMs = 40;
    const int amplitude = 255;
    const wait = Duration(milliseconds: 1500);

    for (final HapticUsage usage in HapticUsage.values) {
      for (var i = 1; i <= 2; i++) {
        debugPrint(
          'PROBE t=${DateTime.now().toIso8601String()} '
          'accion=pulse usage=${usage.name}#$i dur=$durationMs',
        );
        await haptics.pulse(
          usage: usage,
          durationMs: durationMs,
          amplitude: amplitude,
        );
        await Future<void>.delayed(wait);
      }
    }

    debugPrint('PROBE fin');

    // Solo se comprueba que las llamadas no lanzaron; la vibración no se puede leer desde Dart.
    expect(tester.takeException(), isNull);
  });
}
