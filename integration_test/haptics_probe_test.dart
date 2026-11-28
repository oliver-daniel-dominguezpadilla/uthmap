// Probe de hápticos/ sonido en dispositivo real (T18). No arregla nada: solo dispara y marca.
// Un test "verde" NO significa "vibra": el veredicto está en `dumpsys vibrator_manager`, no en Dart.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('probe háptico', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('probe'))),
      ),
    );

    const wait = Duration(milliseconds: 1500);

    for (var i = 1; i <= 3; i++) {
      debugPrint(
        'PROBE t=${DateTime.now().toIso8601String()} accion=lightImpact#$i',
      );
      await HapticFeedback.lightImpact();
      await Future<void>.delayed(wait);
    }

    for (var i = 1; i <= 3; i++) {
      debugPrint(
        'PROBE t=${DateTime.now().toIso8601String()} accion=heavyImpact#$i',
      );
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(wait);
    }

    debugPrint('PROBE t=${DateTime.now().toIso8601String()} accion=vibrate');
    await HapticFeedback.vibrate();
    await Future<void>.delayed(wait);

    debugPrint('PROBE t=${DateTime.now().toIso8601String()} accion=alert');
    await SystemSound.play(SystemSoundType.alert);
    await Future<void>.delayed(wait);

    debugPrint('PROBE fin');

    // Solo se comprueba que las llamadas no lanzaron; la vibración no se puede leer desde Dart.
    expect(tester.takeException(), isNull);
  });
}
