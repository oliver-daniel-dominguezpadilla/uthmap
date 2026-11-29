// Probe extremo a extremo de la llegada de Modo A (T19d). No arregla nada: solo dispara y marca.
// Un test "verde" NO significa "vibra": el veredicto está en `dumpsys vibrator_manager`, no en Dart.
// Sin campus ni GPS real: el fix se inyecta por `debugIngestFix`, el mismo camino que un `Position`.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:uthmap/data/catalog_repository.dart';
import 'package:uthmap/data/models.dart';
import 'package:uthmap/state/navigation_controller.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('llegada Modo A por el canal real', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('probe'))),
      ),
    );

    // Catálogo incluido del proyecto, reducido a un edificio con
    // ENTRADA_PRINCIPAL para que el único aviso posible sea el de llegada.
    final Catalog bundled = await CatalogRepository().loadBundled();
    final Building building = bundled.buildings.firstWhere(
      (candidate) => candidate.coordinates.any(
        (coordinate) => coordinate.type == CoordinateType.entradaPrincipal,
      ),
    );
    final Catalog catalog = Catalog(
      version: bundled.version,
      buildings: <Building>[building],
      originLat: bundled.originLat,
      originLng: bundled.originLng,
    );
    final BuildingCoordinate entrance = building.mainEntrance!;

    // Sin `haptics` inyectado: el valor por defecto es el canal real.
    final NavigationController controller = NavigationController(
      catalog: catalog,
    );

    var arrived = false;
    controller.onArrival = (Building building) {
      arrived = true;
      debugPrint(
        'PROBE t=${DateTime.now().toIso8601String()} '
        'onArrival edificio=${building.code}',
      );
    };
    controller.selectTarget(building);

    debugPrint(
      'PROBE t=${DateTime.now().toIso8601String()} inicio '
      'edificio=${building.code} radio=${building.coverageRadiusM} '
      'entrada=${entrance.lat},${entrance.lng}',
    );

    controller.debugIngestFix(
      lat: entrance.lat,
      lng: entrance.lng,
      accuracyM: 5,
      timestamp: DateTime.now(),
    );

    debugPrint(
      'PROBE t=${DateTime.now().toIso8601String()} fix inyectado '
      'd=0m accuracyM=5 arrived=${controller.arrived}',
    );

    expect(controller.arrived, isTrue);

    // Da tiempo al segundo pulso (120 ms) y al canal nativo a completar.
    await Future<void>.delayed(const Duration(seconds: 2));

    debugPrint('PROBE t=${DateTime.now().toIso8601String()} fin');

    expect(arrived, isTrue);
    expect(tester.takeException(), isNull);

    controller.dispose();
  });
}
