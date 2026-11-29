import 'package:flutter_test/flutter_test.dart';
import 'package:uthmap/core/geo.dart';
import 'package:uthmap/core/haptics.dart';
import 'package:uthmap/data/catalog_repository.dart';
import 'package:uthmap/data/models.dart';
import 'package:uthmap/state/navigation_controller.dart';

/// Doble de [Haptics] que registra cada pulso sin tocar canales reales.
class _RecordingHaptics implements Haptics {
  final List<({HapticUsage usage, int durationMs})> calls =
      <({HapticUsage usage, int durationMs})>[];

  @override
  Future<void> pulse({
    required HapticUsage usage,
    required int durationMs,
    int amplitude = 255,
  }) async {
    calls.add((usage: usage, durationMs: durationMs));
  }
}

/// Copia de [building] con otro radio de cobertura.
Building _withCoverage(Building building, double coverageRadiusM) => Building(
  id: building.id,
  code: building.code,
  name: building.name,
  description: building.description,
  category: building.category,
  areaLabel: building.areaLabel,
  hours: building.hours,
  coverageRadiusM: coverageRadiusM,
  dependencies: building.dependencies,
  tags: building.tags,
  photoAsset: building.photoAsset,
  videoAsset: building.videoAsset,
  footprint: building.footprint,
  photoUrl: building.photoUrl,
  videoUrl: building.videoUrl,
  coordinates: building.coordinates,
);

Catalog _withBuildings(Catalog catalog, List<Building> buildings) => Catalog(
  version: catalog.version,
  buildings: buildings,
  originLat: catalog.originLat,
  originLng: catalog.originLng,
  skipped: catalog.skipped,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Catalog catalog;
  final t0 = DateTime(2026, 3, 10, 12, 0, 0);

  setUpAll(() async {
    catalog = await CatalogRepository().loadBundled();
  });

  testWidgets('llegada Modo A: doble pulso notification de 40 ms', (
    tester,
  ) async {
    final haptics = _RecordingHaptics();
    final building = _withCoverage(catalog.buildings.first, 10);
    final controller = NavigationController(
      catalog: _withBuildings(catalog, [building]),
      clock: () => t0,
      haptics: haptics,
    )..debugUseRealSensors();

    controller.selectTarget(building);
    final entrance = building.mainEntrance!.point;
    controller.debugIngestFix(
      lat: entrance.lat,
      lng: entrance.lng,
      accuracyM: 5,
      timestamp: t0,
    );

    expect(controller.arrived, isTrue);
    await tester.pump();
    expect(haptics.calls, <({HapticUsage usage, int durationMs})>[
      (usage: HapticUsage.notification, durationMs: 40),
    ]);

    await tester.pump(const Duration(milliseconds: 120));

    expect(haptics.calls, <({HapticUsage usage, int durationMs})>[
      (usage: HapticUsage.notification, durationMs: 40),
      (usage: HapticUsage.notification, durationMs: 40),
    ]);
  });

  testWidgets('llegada Modo A: el segundo pulso no llega antes de 120 ms', (
    tester,
  ) async {
    final haptics = _RecordingHaptics();
    final building = _withCoverage(catalog.buildings.first, 10);
    final controller = NavigationController(
      catalog: _withBuildings(catalog, [building]),
      clock: () => t0,
      haptics: haptics,
    )..debugUseRealSensors();

    controller.selectTarget(building);
    final entrance = building.mainEntrance!.point;
    controller.debugIngestFix(
      lat: entrance.lat,
      lng: entrance.lng,
      accuracyM: 5,
      timestamp: t0,
    );

    expect(haptics.calls, hasLength(1));

    await tester.pump(const Duration(milliseconds: 119));

    expect(haptics.calls, hasLength(1));

    await tester.pump(const Duration(milliseconds: 1));

    expect(haptics.calls, hasLength(2));
  });

  testWidgets('Modo B: la geocerca emite un pulso alarm de 120 ms', (
    tester,
  ) async {
    final haptics = _RecordingHaptics();
    final controller = NavigationController(
      catalog: catalog,
      clock: () => t0,
      haptics: haptics,
    )..debugUseRealSensors();

    controller.clearTarget();
    final point = catalog.buildings.first.coordinates.first.point;
    controller.debugIngestFix(
      lat: point.lat,
      lng: point.lng,
      accuracyM: 5,
      timestamp: t0,
    );

    await tester.pump();

    expect(controller.nearby, isNotNull);
    expect(haptics.calls, <({HapticUsage usage, int durationMs})>[
      (usage: HapticUsage.alarm, durationMs: 120),
    ]);
  });

  testWidgets('contrario: fix descartado o fuera de alcance no emite pulsos', (
    tester,
  ) async {
    final rejected = _RecordingHaptics();
    final building = _withCoverage(catalog.buildings.first, 10);
    final withTarget = NavigationController(
      catalog: _withBuildings(catalog, [building]),
      clock: () => t0,
      haptics: rejected,
    )..debugUseRealSensors();
    withTarget.selectTarget(building);
    final entrance = building.mainEntrance!.point;

    withTarget.debugIngestFix(
      lat: entrance.lat,
      lng: entrance.lng,
      accuracyM: 31,
      timestamp: t0,
    );

    await tester.pump(const Duration(milliseconds: 200));

    expect(withTarget.arrived, isFalse);
    expect(rejected.calls, isEmpty);

    final farAway = _RecordingHaptics();
    final explore =
        NavigationController(
            catalog: catalog,
            clock: () => t0,
            haptics: farAway,
          )
          ..debugUseRealSensors()
          ..clearTarget();

    explore.debugIngestFix(
      lat: campusOriginLat + 0.02,
      lng: campusOriginLng + 0.02,
      accuracyM: 5,
      timestamp: t0,
    );

    await tester.pump(const Duration(milliseconds: 200));

    expect(explore.nearby, isNull);
    expect(farAway.calls, isEmpty);
  });
}
