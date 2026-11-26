import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_app/data/workshop_store.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';

void main() {
  group('JsonFileWorkshopStore & WorkshopController', () {
    test(
      'persists atomically via JsonFileWorkshopStore and isolates Admin actions',
      () async {
        final tmpDir = await Directory.systemTemp.createTemp(
          'bengkelku_store_',
        );
        addTearDown(() async {
          if (await tmpDir.exists()) {
            await tmpDir.delete(recursive: true);
          }
        });

        final stateFile = File(
          '${tmpDir.path}${Platform.pathSeparator}workshop_state.json',
        );
        final store = JsonFileWorkshopStore(stateFile);
        final controller = WorkshopController(store: store);

        await controller.init();
        expect(controller.snapshot.catalog.length, 8);
        expect(controller.isAdminUnlocked, isFalse);

        // Admin actions blocked while locked
        await expectLater(
          controller.restockItem(
            catalogItemId: controller.snapshot.catalog.first.id,
            deltaQty: 5,
          ),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          controller.upsertCatalogItem(
            sku: 'JASA-NEW-01',
            name: 'Cek Kelistrikan',
            kind: CatalogKind.jasa,
            unit: 'jasa',
            priceIdr: 40000,
            stockQty: 0,
            minStock: 0,
          ),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          controller.updateWorkshopSettings(
            workshopName: 'Bengkel Baru',
            workshopPhone: '081200001111',
          ),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          controller.changeAdminPin(currentPin: '123456', newPin: '654321'),
          throwsA(isA<AuthException>()),
        );
        await expectLater(
          controller.resetToDemoSeed(),
          throwsA(isA<AuthException>()),
        );

        // Wrong PIN increments failures & rejects
        await expectLater(
          controller.unlockAdmin('999999'),
          throwsA(isA<AuthException>()),
        );

        // Default demo PIN unlocks admin
        await controller.unlockAdmin('123456');
        expect(controller.isAdminUnlocked, isTrue);

        final lowOil = controller.snapshot.catalog.firstWhere(
          (c) => c.sku == 'PART-OLY-YML',
        );
        await controller.restockItem(catalogItemId: lowOil.id, deltaQty: 6);
        expect(
          controller.snapshot.catalog
              .firstWhere((c) => c.id == lowOil.id)
              .stockQty,
          10,
        );

        // Reload from disk in a fresh controller to verify atomic persistence
        final reloaded = WorkshopController(
          store: JsonFileWorkshopStore(stateFile),
        );
        await reloaded.init();
        expect(
          reloaded.snapshot.catalog
              .firstWhere((c) => c.sku == 'PART-OLY-YML')
              .stockQty,
          10,
        );
      },
    );

    test(
      'serializes concurrent mutations without losing stock updates',
      () async {
        final controller = WorkshopController(store: InMemoryWorkshopStore());
        await controller.init();
        final srv4 = controller.snapshot.orders.firstWhere(
          (o) => o.orderCode == 'SRV-004',
        );
        final busi = controller.snapshot.catalog.firstWhere(
          (c) => c.sku == 'PART-BUS-NGK',
        );
        final initialStock = busi.stockQty;

        await Future.wait([
          controller.addOrderLineItem(
            orderId: srv4.id,
            catalogItemId: busi.id,
            qty: 1,
          ),
          controller.addOrderLineItem(
            orderId: srv4.id,
            catalogItemId: busi.id,
            qty: 2,
          ),
        ]);

        final updatedStock = controller.snapshot.catalog
            .firstWhere((c) => c.id == busi.id)
            .stockQty;
        expect(updatedStock, initialStock - 3);
        final updatedOrder = controller.snapshot.orders.firstWhere(
          (o) => o.id == srv4.id,
        );
        expect(updatedOrder.items.fold<int>(0, (sum, i) => sum + i.qty), 3);
      },
    );
  });
}
