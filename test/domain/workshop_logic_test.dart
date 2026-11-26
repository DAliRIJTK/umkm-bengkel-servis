import 'package:flutter_test/flutter_test.dart';
import 'package:umkm_app/data/workshop_seed.dart';
import 'package:umkm_app/domain/order_state_machine.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';

void main() {
  final baseTime = DateTime(2026, 11, 26, 9, 0);

  group('Seed & JSON snapshot', () {
    test(
      'seed creates 8 catalog items (2 low stock) and 5 realistic orders',
      () {
        final snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        expect(snap.catalog.length, 8);
        expect(snap.orders.length, 5);

        final lowStock = snap.catalog.where((c) => c.isLowStock).toList();
        expect(lowStock.length, 2);
        expect(
          lowStock.map((e) => e.sku),
          containsAll(['PART-OLY-YML', 'PART-KMP-HND']),
        );

        final srv1 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-001');
        expect(srv1.status, OrderStatus.selesai);
        expect(srv1.totalIdr, 147000);
        expect(srv1.paidIdr, 50000);
        expect(srv1.remainingIdr, 97000);

        final roundTrip = WorkshopSnapshot.fromJson(snap.toJson());
        expect(roundTrip.orders.length, 5);
        expect(roundTrip.catalog.length, 8);
        expect(roundTrip.settings.workshopName, snap.settings.workshopName);
      },
    );
  });

  group('Input validation & duplicate protection', () {
    test(
      'rejects invalid plate, short phone, negative odometer, and active duplicate plate',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);

        expect(
          () => WorkshopLogic.createOrder(
            snap,
            plateNumber: '123',
            vehicleModel: 'Honda Beat',
            customerName: 'Andi',
            customerPhone: '08123456789',
            odometerKm: 12000,
            complaint: 'Servis ringan',
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(
          () => WorkshopLogic.createOrder(
            snap,
            plateNumber: 'B 9999 XYZ',
            vehicleModel: 'Honda Beat',
            customerName: 'Andi',
            customerPhone: '08123',
            odometerKm: 12000,
            complaint: 'Servis ringan',
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(
          () => WorkshopLogic.createOrder(
            snap,
            plateNumber: 'B 9999 XYZ',
            vehicleModel: 'Honda Beat',
            customerName: 'Andi',
            customerPhone: '08123456789',
            odometerKm: -5,
            complaint: 'Servis ringan',
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        // B 4821 KLM is currently active (SELESAI, not DIAMBIL/DIBATALKAN)
        expect(
          () => WorkshopLogic.createOrder(
            snap,
            plateNumber: 'b4821klm',
            vehicleModel: 'Honda Beat FI',
            customerName: 'Pak Budi',
            customerPhone: '081234567890',
            odometerKm: 25000,
            complaint: 'Cek ulang',
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        // B 5120 RTY is already DIAMBIL, so creating a fresh WO for it succeeds
        snap = WorkshopLogic.createOrder(
          snap,
          plateNumber: ' b 5120 rty ',
          vehicleModel: 'Yamaha Mio M3',
          customerName: 'Pak Agus',
          customerPhone: '0813-4444-5555',
          odometerKm: 33200,
          complaint: 'Ganti kampas rem',
          now: baseTime,
        );
        final created = snap.orders.first;
        expect(created.plateNumber, 'B 5120 RTY');
        expect(created.orderCode, 'SRV-006');
        expect(created.status, OrderStatus.antri);
      },
    );
  });

  group('Atomic sparepart stock ledger', () {
    test(
      'deducts stock on add, rejects insufficient stock, and refunds on remove & cancel',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        final srv2 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-002');
        final kampas = snap.catalog.firstWhere((c) => c.sku == 'PART-KMP-HND');
        expect(kampas.stockQty, 3);

        // Exceeding stock fails atomically
        expect(
          () => WorkshopLogic.addLineItem(
            snap,
            orderId: srv2.id,
            catalogItemId: kampas.id,
            qty: 4,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        // Add 2 kampas -> stock becomes 1
        snap = WorkshopLogic.addLineItem(
          snap,
          orderId: srv2.id,
          catalogItemId: kampas.id,
          qty: 2,
          now: baseTime,
        );
        expect(snap.catalog.firstWhere((c) => c.id == kampas.id).stockQty, 1);

        // Remove line -> stock returns to 3
        final addedLine = snap.orders
            .firstWhere((o) => o.id == srv2.id)
            .items
            .firstWhere((l) => l.catalogItemId == kampas.id);
        snap = WorkshopLogic.removeLineItem(
          snap,
          orderId: srv2.id,
          lineItemId: addedLine.id,
          now: baseTime,
        );
        expect(snap.catalog.firstWhere((c) => c.id == kampas.id).stockQty, 3);

        // Add 2 again then cancel order -> stock returns to 3
        snap = WorkshopLogic.addLineItem(
          snap,
          orderId: srv2.id,
          catalogItemId: kampas.id,
          qty: 2,
          now: baseTime,
        );
        expect(snap.catalog.firstWhere((c) => c.id == kampas.id).stockQty, 1);

        snap = WorkshopLogic.transitionOrderStatus(
          snap,
          orderId: srv2.id,
          nextStatus: OrderStatus.dibatalkan,
          now: baseTime,
        );
        expect(snap.catalog.firstWhere((c) => c.id == kampas.id).stockQty, 3);
        // Note: SRV-002 also had Oli Yamalube (1x), which returns from 4 -> 5
        expect(
          snap.catalog.firstWhere((c) => c.sku == 'PART-OLY-YML').stockQty,
          5,
        );
      },
    );
  });

  group('Order state machine & payment gate', () {
    test(
      'blocks illegal state transitions and blocks Diambil while unpaid or empty',
      () {
        expect(OrderStateMachine.nextOptions(OrderStatus.diambil), isEmpty);
        expect(
          OrderStateMachine.nextOptions(OrderStatus.selesai),
          containsAll([
            OrderStatus.diambil,
            OrderStatus.dikerjakan,
            OrderStatus.dibatalkan,
          ]),
        );
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        final srv4 = snap.orders.firstWhere(
          (o) => o.orderCode == 'SRV-004',
        ); // ANTRI, 0 items
        final srv1 = snap.orders.firstWhere(
          (o) => o.orderCode == 'SRV-001',
        ); // SELESAI, remaining 97000
        final srv5 = snap.orders.firstWhere(
          (o) => o.orderCode == 'SRV-005',
        ); // DIAMBIL (terminal)

        // Illegal skip ANTRI -> SELESAI
        expect(
          () => WorkshopLogic.transitionOrderStatus(
            snap,
            orderId: srv4.id,
            nextStatus: OrderStatus.selesai,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        // Terminal DIAMBIL -> DIKERJAKAN forbidden
        expect(
          () => WorkshopLogic.transitionOrderStatus(
            snap,
            orderId: srv5.id,
            nextStatus: OrderStatus.dikerjakan,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        // SELESAI -> DIAMBIL blocked while remainingIdr == 97000
        expect(
          () => WorkshopLogic.transitionOrderStatus(
            snap,
            orderId: srv1.id,
            nextStatus: OrderStatus.diambil,
            now: baseTime,
          ),
          throwsA(isA<ConflictException>()),
        );

        // Overpayment (> remainingIdr) rejected
        expect(
          () => WorkshopLogic.recordPayment(
            snap,
            orderId: srv1.id,
            amountIdr: 100000,
            method: PaymentMethod.tunai,
            now: baseTime,
          ),
          throwsA(isA<ValidationException>()),
        );

        // Exact payment clears balance, then Diambil succeeds and sets next service reminder
        snap = WorkshopLogic.recordPayment(
          snap,
          orderId: srv1.id,
          amountIdr: 97000,
          method: PaymentMethod.transfer,
          now: baseTime,
        );
        snap = WorkshopLogic.transitionOrderStatus(
          snap,
          orderId: srv1.id,
          nextStatus: OrderStatus.diambil,
          now: baseTime,
        );

        final updatedSrv1 = snap.orders.firstWhere((o) => o.id == srv1.id);
        expect(updatedSrv1.status, OrderStatus.diambil);
        expect(updatedSrv1.remainingIdr, 0);
        expect(updatedSrv1.nextServiceKm, updatedSrv1.odometerKm + 2000);
        expect(
          updatedSrv1.nextServiceDate,
          baseTime.add(const Duration(days: 60)),
        );
      },
    );
  });

  group('Cash recap & WhatsApp receipt formatter', () {
    test(
      'excludes canceled orders from cash recap and formats clean WhatsApp receipt',
      () {
        var snap = WorkshopSeed.createInitialSnapshot(now: baseTime);
        final srv2 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-002');
        // Record DP on SRV-002 then cancel SRV-002 -> must be excluded from active recap
        snap = WorkshopLogic.recordPayment(
          snap,
          orderId: srv2.id,
          amountIdr: 20000,
          method: PaymentMethod.tunai,
          now: baseTime,
        );
        snap = WorkshopLogic.transitionOrderStatus(
          snap,
          orderId: srv2.id,
          nextStatus: OrderStatus.dibatalkan,
          now: baseTime,
        );

        final recap = WorkshopLogic.computeCashRecap(snap);
        // Active payments: SRV-001 (50k QRIS) + SRV-005 (73k Tunai) = 123k
        expect(recap.totalRevenueIdr, 123000);
        expect(recap.byMethod[PaymentMethod.tunai], 73000);
        expect(recap.byMethod[PaymentMethod.qris], 50000);
        expect(recap.byMethod[PaymentMethod.transfer], 0);
        // Only SRV-001 has unpaid balance 97k (SRV-002 is canceled, SRV-003/004 have 0 items)
        expect(recap.outstandingReceivablesIdr, 97000);

        final srv1 = snap.orders.firstWhere((o) => o.orderCode == 'SRV-001');
        final nota = WhatsAppReceiptFormatter.format(srv1, snap.settings);
        expect(nota, contains('B 4821 KLM'));
        expect(nota, contains('SRV-001'));
        expect(nota, contains('Rp 147.000'));
        expect(nota, contains('Rp 97.000'));
        expect(nota, contains('26.500 km'));
      },
    );
  });
}
