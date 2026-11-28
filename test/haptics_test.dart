import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uthmap/core/haptics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('uthmap/haptics');
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final List<MethodCall> calls = <MethodCall>[];

  void mockHandler(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (MethodCall call) {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(() {
    calls.clear();
    mockHandler((MethodCall call) async => true);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    calls.clear();
  });

  test('pulse envía usage/durationMs/amplitude al canal nativo', () async {
    const ChannelHaptics haptics = ChannelHaptics();

    await haptics.pulse(usage: HapticUsage.touch, durationMs: 40);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'pulse');
    expect(calls.single.arguments, <String, Object>{
      'usage': 'touch',
      'durationMs': 40,
      'amplitude': 255,
    });
  });

  test('mapea notification y alarm a sus strings', () async {
    const ChannelHaptics haptics = ChannelHaptics();

    await haptics.pulse(usage: HapticUsage.notification, durationMs: 120);
    await haptics.pulse(usage: HapticUsage.alarm, durationMs: 250);

    expect(calls, hasLength(2));
    expect(
      (calls[0].arguments as Map<Object?, Object?>)['usage'],
      'notification',
    );
    expect((calls[1].arguments as Map<Object?, Object?>)['usage'], 'alarm');
  });

  test('recorta durationMs y amplitude fuera de rango', () async {
    const ChannelHaptics haptics = ChannelHaptics();

    await haptics.pulse(usage: HapticUsage.touch, durationMs: 40, amplitude: 0);
    await haptics.pulse(
      usage: HapticUsage.touch,
      durationMs: 40,
      amplitude: 999,
    );
    await haptics.pulse(
      usage: HapticUsage.touch,
      durationMs: 0,
      amplitude: 255,
    );
    await haptics.pulse(
      usage: HapticUsage.touch,
      durationMs: 5000,
      amplitude: 255,
    );

    final List<Object?> amplitudes = calls
        .map(
          (MethodCall call) =>
              (call.arguments as Map<Object?, Object?>)['amplitude'],
        )
        .toList();
    final List<Object?> durations = calls
        .map(
          (MethodCall call) =>
              (call.arguments as Map<Object?, Object?>)['durationMs'],
        )
        .toList();
    expect(amplitudes, <Object?>[1, 255, 255, 255]);
    expect(durations, <Object?>[40, 40, 1, 1000]);
  });

  test('MissingPluginException delega en el fallback inyectado', () async {
    final List<HapticUsage> fallbackUsages = <HapticUsage>[];
    final ChannelHaptics haptics = ChannelHaptics(
      fallback: (HapticUsage usage) async {
        fallbackUsages.add(usage);
      },
    );
    mockHandler(
      (MethodCall call) async => throw MissingPluginException('sin canal'),
    );

    await expectLater(
      haptics.pulse(usage: HapticUsage.notification, durationMs: 60),
      completes,
    );

    expect(fallbackUsages, <HapticUsage>[HapticUsage.notification]);
  });

  test('PlatformException delega en el fallback sin relanzar', () async {
    final List<HapticUsage> fallbackUsages = <HapticUsage>[];
    final ChannelHaptics haptics = ChannelHaptics(
      fallback: (HapticUsage usage) async {
        fallbackUsages.add(usage);
      },
    );
    mockHandler(
      (MethodCall call) async => throw PlatformException(code: 'boom'),
    );

    await expectLater(
      haptics.pulse(usage: HapticUsage.alarm, durationMs: 90),
      completes,
    );

    expect(fallbackUsages, <HapticUsage>[HapticUsage.alarm]);
  });
}
