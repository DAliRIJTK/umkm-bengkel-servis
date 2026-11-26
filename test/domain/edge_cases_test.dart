import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_app/data/workshop_seed.dart';
import 'package:umkm_app/data/workshop_store.dart';
import 'package:umkm_app/domain/pin_crypto.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';

void main() {
  final baseTime = DateTime(2026, 11, 26, 11, 0);

  group('Putaran 1 — UMKM Edge Cases & Dirty Inputs', () {
    test(
      'accepts odometer 0 for new motorcycle but rejects whitespace-only fields',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        snap = WorkshopLogic.createOrder(
          snap,
          plateNumber: 'B 1200 AB',
          vehicleModel: 'Honda Stylo 160',
          customerName: 'Ibu Sari',
          customerPhone: '+62 812-3456-7890',
          odometerKm: 0,
          complaint: 'Cek awal sebelum kirim',
          now: baseTime,
        );
        expect(snap.orders.first.odometerKm, 0);
        expect(snap.orders.first.customerPhone, '6281234567890');

        expect(
          () => WorkshopLogic.createOrder(
            snap,
            plateNumber: 'B 1201 AB',
            vehicleModel: '   ',
            customerName: 'Ibu Sari',
            customerPhone: '081234567890',
            odometerKm: 100,
            complaint: 'Keluhan',
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );
      },
    );

    test(
      'rejects zero/negative qty, zero/negative payment, inactive item, and duplicate SKU',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        final srv4 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-004');
        final srv1 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-001');
        final jasa1 = snap.catalog.firstWhere((c) => c.sku == 'JASA-SRV-RGN');

        expect(
          () => WorkshopLogic.addLineItem(
            snap,
            orderId: srv4.id,
            catalogItemId: jasa1.id,
            qty: 0,
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(
          () => WorkshopLogic.recordPayment(
            snap,
            orderId: srv1.id,
            amountIdr: 0,
            method: PaymentMethod.tunai,
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(
          () => WorkshopLogic.recordPayment(
            snap,
            orderId: srv1.id,
            amountIdr: -5000,
            method: PaymentMethod.qris,
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        // Duplicate SKU rejected
        expect(
          () => WorkshopLogic.upsertCatalogItem(
            snap,
            sku: 'part-oly-mpx',
            name: 'Oli Duplikat',
            kind: CatalogKind.sparepart,
            unit: 'botol',
            priceIdr: 50000,
            stockQty: 5,
            minStock: 2,
          ),
          throwsA(isA<ConflictException>()),
        );

        // Deactivating catalog item blocks adding it to a WO
        snap = WorkshopLogic.upsertCatalogItem(
          snap,
          id: jasa1.id,
          sku: jasa1.sku,
          name: jasa1.name,
          kind: jasa1.kind,
          unit: jasa1.unit,
          priceIdr: jasa1.priceIdr,
          stockQty: 0,
          minStock: 0,
          isActive: false,
        );
        expect(
          () => WorkshopLogic.addLineItem(
            snap,
            orderId: srv4.id,
            catalogItemId: jasa1.id,
            qty: 1,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );
      },
    );

    test(
      'prevents line removal below already paid amount and guards restock bounds',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        // SRV-001 has total 147k, paid DP 50k. Remove Oli (58k) -> total 89k OK;
        // then removing Servis Ringan (65k) would drop total to 24k < 50k paid -> blocked.
        final srv1 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-001');
        final oliLine = srv1.items.firstWhere(
          (i) => i.skuSnapshot == 'PART-OLY-MPX',
        );
        snap = WorkshopLogic.removeLineItem(
          snap,
          orderId: srv1.id,
          lineItemId: oliLine.id,
          now: baseTime,
        );
        final updatedSrv1 = snap.orders.firstWhere((o) => o.id == srv1.id);
        expect(updatedSrv1.totalIdr, 89000);
        expect(
          snap.catalog.firstWhere((c) => c.sku == 'PART-OLY-MPX').stockQty,
          15,
        );

        final srvLine = updatedSrv1.items.firstWhere(
          (i) => i.skuSnapshot == 'JASA-SRV-RGN',
        );
        expect(
          () => WorkshopLogic.removeLineItem(
            snap,
            orderId: srv1.id,
            lineItemId: srvLine.id,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        final jasa = snap.catalog.firstWhere((c) => c.kind == CatalogKind.jasa);
        final kampas = snap.catalog.firstWhere((c) => c.sku == 'PART-KMP-HND');
        expect(
          () => WorkshopLogic.restockCatalogItem(
            snap,
            catalogItemId: jasa.id,
            deltaQty: 5,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => WorkshopLogic.restockCatalogItem(
            snap,
            catalogItemId: kampas.id,
            deltaQty: 0,
          ),
          throwsA(isA<ValidationException>()),
        );
        expect(
          () => WorkshopLogic.restockCatalogItem(
            snap,
            catalogItemId: kampas.id,
            deltaQty: -4,
          ),
          throwsA(isA<ConflictException>()),
        );
      },
    );

    test(
      'sanitizes control chars in WhatsApp receipt and enforces 5-strike PIN lockout in controller',
      () async {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        snap = WorkshopLogic.createOrder(
          snap,
          plateNumber: 'B 9012 ZZZ',
          vehicleModel: 'Honda\nVario\r160',
          customerName: 'Pak\tRoni',
          customerPhone: '08123450000',
          odometerKm: 5000,
          complaint: 'Cek rutin',
          now: baseTime,
        );
        final created = snap.orders.first;
        final nota = WhatsAppReceiptFormatter.format(created, snap.settings);
        expect(nota, contains('Honda Vario 160'));
        expect(nota, contains('Pak Roni'));
        expect(nota.contains('\r'), isFalse);

        var now = baseTime;
        final controller = WorkshopController(
          store: InMemoryWorkshopStore(),
          clock: () => now,
          rateLimiter: PinRateLimiter(clock: () => now),
        );
        await controller.init();

        for (var i = 0; i < 5; i++) {
          await expectLater(
            controller.unlockAdmin('000000'),
            throwsA(isA<AuthException>()),
          );
        }
        expect(controller.isPinRateLimited, isTrue);
        // Even correct PIN is blocked during cooldown
        await expectLater(
          controller.unlockAdmin('123456'),
          throwsA(isA<AuthException>()),
        );

        now = now.add(const Duration(seconds: 31));
        expect(controller.isPinRateLimited, isFalse);
        await controller.unlockAdmin('123456');
        expect(controller.isAdminUnlocked, isTrue);

        await controller.changeAdminPin(currentPin: '123456', newPin: '654321');
        controller.lockAdmin();
        await expectLater(
          controller.unlockAdmin('123456'),
          throwsA(isA<AuthException>()),
        );
        await controller.unlockAdmin('654321');
        expect(controller.isAdminUnlocked, isTrue);
      },
    );

    test(
      'handles corrupted JSON file gracefully with loadError and resetToDemoSeed recovery',
      () async {
        final tmpDir = await Directory.systemTemp.createTemp(
          'bengkelku_corrupt_',
        );
        addTearDown(() async {
          if (await tmpDir.exists()) {
            await tmpDir.delete(recursive: true);
          }
        });

        final corruptFile = File(
          '${tmpDir.path}${Platform.pathSeparator}workshop_state.json',
        );
        await corruptFile.writeAsString('{broken_json');

        final controller = WorkshopController(
          store: JsonFileWorkshopStore(corruptFile),
        );
        await controller.init();
        expect(controller.isLoading, isFalse);
        expect(controller.isReady, isFalse);
        expect(controller.loadError, isNotNull);

        await controller.resetToDemoSeed();
        expect(controller.isReady, isTrue);
        expect(controller.loadError, isNull);
        expect(controller.snapshot.orders.length, 5);
      },
    );

    test(
      'Round 2 spec checks: UC-1 initial items + DP, equal minStock boundary, reopen clears completion, daily recap date filter',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        final jasa1 = snap.catalog.firstWhere((c) => c.sku == 'JASA-SRV-RGN');
        final busi = snap.catalog.firstWhere((c) => c.sku == 'PART-BUS-NGK');

        // UC-1 createOrder with initial items & DP
        snap = WorkshopLogic.createOrder(
          snap,
          plateNumber: 'B 4040 TST',
          vehicleModel: 'Honda Supra X',
          customerName: 'Pak Dedi',
          customerPhone: '081200099988',
          odometerKm: 15000,
          complaint: 'Servis berkala',
          initialItems: [
            (catalogItemId: jasa1.id, qty: 1),
            (catalogItemId: busi.id, qty: 2),
          ],
          initialDpIdr: 50000,
          dpMethod: PaymentMethod.qris,
          now: baseTime,
        );
        final created = snap.orders.first;
        expect(created.totalIdr, 65000 + 48000);
        expect(created.paidIdr, 50000);
        expect(created.remainingIdr, 63000);
        expect(snap.catalog.firstWhere((c) => c.id == busi.id).stockQty, 10);

        // Reopening SELESAI -> DIKERJAKAN clears stale completion/reminder metadata
        final srv1 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-001');
        snap = WorkshopLogic.transitionOrderStatus(
          snap,
          orderId: srv1.id,
          nextStatus: OrderStatus.dikerjakan,
          now: baseTime,
        );
        final reopened = snap.orders.firstWhere((o) => o.id == srv1.id);
        expect(reopened.status, OrderStatus.dikerjakan);
        expect(reopened.completedAt, isNull);
        expect(reopened.nextServiceKm, isNull);
        expect(reopened.nextServiceDate, isNull);

        // DIBATALKAN is terminal and priceIdr <= 0 / stockQty == minStock boundary
        final srv3 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-003');
        snap = WorkshopLogic.transitionOrderStatus(
          snap,
          orderId: srv3.id,
          nextStatus: OrderStatus.dibatalkan,
          now: baseTime,
        );
        expect(
          () => WorkshopLogic.transitionOrderStatus(
            snap,
            orderId: srv3.id,
            nextStatus: OrderStatus.dikerjakan,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );
        expect(
          () => WorkshopLogic.upsertCatalogItem(
            snap,
            sku: 'PART-ZERO',
            name: 'Part Nol',
            kind: CatalogKind.sparepart,
            unit: 'pcs',
            priceIdr: 0,
            stockQty: 5,
            minStock: 2,
          ),
          throwsA(isA<ValidationException>()),
        );

        // Equal stockQty == minStock triggers low-stock warning
        snap = WorkshopLogic.upsertCatalogItem(
          snap,
          sku: 'PART-EQ-MIN',
          name: 'Kabel Gas',
          kind: CatalogKind.sparepart,
          unit: 'pcs',
          priceIdr: 35000,
          stockQty: 3,
          minStock: 3,
        );
        expect(
          snap.catalog.firstWhere((c) => c.sku == 'PART-EQ-MIN').isLowStock,
          isTrue,
        );

        // Daily cash recap date filter isolates payments on baseTime vs next day
        final todayRecap = WorkshopLogic.computeCashRecap(
          snap,
          forDate: baseTime,
        );
        expect(
          todayRecap.totalRevenueIdr,
          173000,
        ); // 50k SRV-001 + 73k SRV-005 + 50k new WO
        final nextDayRecap = WorkshopLogic.computeCashRecap(
          snap,
          forDate: baseTime.add(const Duration(days: 1)),
        );
        expect(nextDayRecap.totalRevenueIdr, 0);
      },
    );
  });
}
