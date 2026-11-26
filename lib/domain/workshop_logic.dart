import 'package:umkm_app/domain/order_state_machine.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/domain/workshop_validators.dart';

/// Formats integer Rupiah values with Indonesian dot thousand separators.
String formatIdr(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write('.');
    }
    buf.write(digits[i]);
  }
  return '${isNegative ? '-' : ''}Rp $buf';
}

/// Formats integer quantities like odometer kilometers with dot separators.
String formatNumber(int value) {
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write('.');
    }
    buf.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$buf';
}

/// Formats date cleanly as DD/MM/YYYY.
String formatDateDdMmYyyy(DateTime dt) {
  final dd = dt.day.toString().padLeft(2, '0');
  final mm = dt.month.toString().padLeft(2, '0');
  return '$dd/$mm/${dt.year}';
}

typedef InitialOrderItemSpec = ({String catalogItemId, int qty});

class WorkshopLogic {
  static WorkshopSnapshot createOrder(
    WorkshopSnapshot snapshot, {
    required String plateNumber,
    required String vehicleModel,
    required String customerName,
    required String customerPhone,
    required int odometerKm,
    required String complaint,
    String mechanicName = 'Bang Hendra',
    List<InitialOrderItemSpec> initialItems = const [],
    int initialDpIdr = 0,
    PaymentMethod dpMethod = PaymentMethod.tunai,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final plate = WorkshopValidators.normalizePlate(plateNumber);
    final model = WorkshopValidators.requireNonBlank(
      vehicleModel,
      'Model motor',
      field: 'vehicleModel',
      maxLength: 80,
    );
    final custName = WorkshopValidators.requireNonBlank(
      customerName,
      'Nama pelanggan',
      field: 'customerName',
      maxLength: 80,
    );
    final phone = WorkshopValidators.normalizePhone(customerPhone);
    WorkshopValidators.requireNonNegativeInt(
      odometerKm,
      'Odometer (km)',
      field: 'odometerKm',
    );
    WorkshopValidators.requireNonNegativeInt(
      initialDpIdr,
      'Nominal DP',
      field: 'initialDpIdr',
    );
    final cleanComplaint = WorkshopValidators.requireNonBlank(
      complaint,
      'Keluhan servis',
      field: 'complaint',
      maxLength: 300,
    );
    final cleanMechanic = WorkshopValidators.requireNonBlank(
      mechanicName,
      'Nama mekanik',
      field: 'mechanicName',
      maxLength: 64,
    );

    final hasActiveDuplicate = snapshot.orders.any(
      (o) => o.status.isActiveQueue && o.plateNumber == plate,
    );
    if (hasActiveDuplicate) {
      throw ConflictException(
        'Motor $plate masih memiliki work order aktif di antrean.',
        field: 'plateNumber',
      );
    }

    final seq = snapshot.nextOrderSeq;
    final orderCode = 'SRV-${seq.toString().padLeft(3, '0')}';
    final created = ServiceOrder(
      id: 'wo-$seq-${ts.millisecondsSinceEpoch}',
      orderCode: orderCode,
      plateNumber: plate,
      vehicleModel: model,
      customerName: custName,
      customerPhone: phone,
      odometerKm: odometerKm,
      complaint: cleanComplaint,
      mechanicName: cleanMechanic,
      status: OrderStatus.antri,
      createdAt: ts,
      updatedAt: ts,
    );

    var next = snapshot.copyWith(
      orders: [created, ...snapshot.orders],
      nextOrderSeq: seq + 1,
    );

    for (final spec in initialItems) {
      next = addLineItem(
        next,
        orderId: created.id,
        catalogItemId: spec.catalogItemId,
        qty: spec.qty,
        now: ts,
      );
    }

    if (initialDpIdr > 0) {
      next = recordPayment(
        next,
        orderId: created.id,
        amountIdr: initialDpIdr,
        method: dpMethod,
        note: 'DP saat pendaftaran',
        now: ts,
      );
    }

    return next;
  }

  static WorkshopSnapshot addLineItem(
    WorkshopSnapshot snapshot, {
    required String orderId,
    required String catalogItemId,
    required int qty,
    DateTime? now,
  }) {
    WorkshopValidators.requirePositiveInt(qty, 'Jumlah item', field: 'qty');
    final ts = now ?? DateTime.now();

    final orderIndex = snapshot.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex < 0) {
      throw const ConflictException('Work order tidak ditemukan.');
    }
    final order = snapshot.orders[orderIndex];
    if (order.status.isTerminal) {
      throw ConflictException(
        'Work order ${order.status.label} tidak dapat diubah lagi.',
      );
    }

    final catIndex = snapshot.catalog.indexWhere((c) => c.id == catalogItemId);
    if (catIndex < 0) {
      throw const ConflictException('Item katalog tidak ditemukan.');
    }
    final catalogItem = snapshot.catalog[catIndex];
    if (!catalogItem.isActive) {
      throw ConflictException('Item ${catalogItem.name} sedang nonaktif.');
    }

    final updatedCatalog = List<CatalogItem>.from(snapshot.catalog);
    if (catalogItem.kind == CatalogKind.sparepart) {
      if (catalogItem.stockQty < qty) {
        throw ConflictException(
          'Stok ${catalogItem.name} tersisa ${catalogItem.stockQty} ${catalogItem.unit}, tidak cukup untuk qty $qty.',
          field: 'qty',
        );
      }
      updatedCatalog[catIndex] = catalogItem.copyWith(
        stockQty: catalogItem.stockQty - qty,
      );
    }

    final itemSeq = snapshot.nextItemSeq;
    final lineItem = OrderLineItem(
      id: 'li-$itemSeq-${ts.millisecondsSinceEpoch}',
      catalogItemId: catalogItem.id,
      skuSnapshot: catalogItem.sku,
      nameSnapshot: catalogItem.name,
      kindSnapshot: catalogItem.kind,
      unitSnapshot: catalogItem.unit,
      qty: qty,
      unitPriceIdr: catalogItem.priceIdr,
    );

    final updatedOrders = List<ServiceOrder>.from(snapshot.orders);
    updatedOrders[orderIndex] = order.copyWith(
      items: [...order.items, lineItem],
      updatedAt: ts,
    );

    return snapshot.copyWith(
      catalog: updatedCatalog,
      orders: updatedOrders,
      nextItemSeq: itemSeq + 1,
    );
  }

  static WorkshopSnapshot removeLineItem(
    WorkshopSnapshot snapshot, {
    required String orderId,
    required String lineItemId,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final orderIndex = snapshot.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex < 0) {
      throw const ConflictException('Work order tidak ditemukan.');
    }
    final order = snapshot.orders[orderIndex];
    if (order.status.isTerminal) {
      throw ConflictException(
        'Work order ${order.status.label} tidak dapat diubah lagi.',
      );
    }

    final lineIndex = order.items.indexWhere((i) => i.id == lineItemId);
    if (lineIndex < 0) {
      throw const ConflictException('Baris item tidak ditemukan.');
    }
    final removed = order.items[lineIndex];
    final nextItems = List<OrderLineItem>.from(order.items)
      ..removeAt(lineIndex);

    final nextTotal = nextItems.fold<int>(0, (sum, i) => sum + i.subtotalIdr);
    if (order.paidIdr > nextTotal) {
      throw const ConflictException(
        'Tidak dapat menghapus item karena total tagihan akan lebih kecil dari pembayaran yang sudah masuk.',
      );
    }

    final updatedCatalog = List<CatalogItem>.from(snapshot.catalog);
    if (removed.kindSnapshot == CatalogKind.sparepart) {
      final catIndex = updatedCatalog.indexWhere(
        (c) => c.id == removed.catalogItemId,
      );
      if (catIndex >= 0) {
        final cur = updatedCatalog[catIndex];
        updatedCatalog[catIndex] = cur.copyWith(
          stockQty: cur.stockQty + removed.qty,
        );
      }
    }

    final updatedOrders = List<ServiceOrder>.from(snapshot.orders);
    updatedOrders[orderIndex] = order.copyWith(items: nextItems, updatedAt: ts);

    return snapshot.copyWith(catalog: updatedCatalog, orders: updatedOrders);
  }

  static WorkshopSnapshot transitionOrderStatus(
    WorkshopSnapshot snapshot, {
    required String orderId,
    required OrderStatus nextStatus,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final orderIndex = snapshot.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex < 0) {
      throw const ConflictException('Work order tidak ditemukan.');
    }
    final order = snapshot.orders[orderIndex];
    OrderStateMachine.validateTransition(order, nextStatus);

    final updatedCatalog = List<CatalogItem>.from(snapshot.catalog);
    if (nextStatus == OrderStatus.dibatalkan) {
      // Refund all consumed spareparts atomically back to catalog stock.
      for (final line in order.items) {
        if (line.kindSnapshot == CatalogKind.sparepart) {
          final catIndex = updatedCatalog.indexWhere(
            (c) => c.id == line.catalogItemId,
          );
          if (catIndex >= 0) {
            final cur = updatedCatalog[catIndex];
            updatedCatalog[catIndex] = cur.copyWith(
              stockQty: cur.stockQty + line.qty,
            );
          }
        }
      }
    }

    int? nextServiceKm = order.nextServiceKm;
    DateTime? nextServiceDate = order.nextServiceDate;
    DateTime? completedAt = order.completedAt;
    var clearCompletion = false;

    if (nextStatus == OrderStatus.selesai ||
        nextStatus == OrderStatus.diambil) {
      completedAt ??= ts;
      nextServiceKm = order.odometerKm + snapshot.settings.defaultNextServiceKm;
      nextServiceDate = ts.add(
        Duration(days: snapshot.settings.defaultNextServiceDays),
      );
    } else if (nextStatus == OrderStatus.dikerjakan &&
        order.status == OrderStatus.selesai) {
      // Clear stale completion/reminder metadata when reopening a finished order.
      clearCompletion = true;
    }

    final updatedOrders = List<ServiceOrder>.from(snapshot.orders);
    updatedOrders[orderIndex] = order.copyWith(
      status: nextStatus,
      nextServiceKm: nextServiceKm,
      nextServiceDate: nextServiceDate,
      completedAt: completedAt,
      clearCompletion: clearCompletion,
      updatedAt: ts,
    );

    return snapshot.copyWith(catalog: updatedCatalog, orders: updatedOrders);
  }

  static WorkshopSnapshot recordPayment(
    WorkshopSnapshot snapshot, {
    required String orderId,
    required int amountIdr,
    required PaymentMethod method,
    String note = '',
    DateTime? now,
  }) {
    WorkshopValidators.requirePositiveInt(
      amountIdr,
      'Nominal pembayaran',
      field: 'amountIdr',
    );
    final ts = now ?? DateTime.now();
    final orderIndex = snapshot.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex < 0) {
      throw const ConflictException('Work order tidak ditemukan.');
    }
    final order = snapshot.orders[orderIndex];
    if (order.status.isTerminal) {
      throw ConflictException(
        'Tidak dapat mencatat pembayaran pada work order ${order.status.label}.',
      );
    }
    if (order.items.isEmpty) {
      throw const ConflictException(
        'Tambahkan item jasa atau sparepart sebelum menerima pembayaran.',
      );
    }
    if (amountIdr > order.remainingIdr) {
      throw ValidationException(
        'Nominal melebihi sisa tagihan (${formatIdr(order.remainingIdr)}).',
        field: 'amountIdr',
      );
    }

    final kind = amountIdr == order.remainingIdr
        ? PaymentKind.pelunasan
        : PaymentKind.dp;
    final itemSeq = snapshot.nextItemSeq;
    final entry = PaymentEntry(
      id: 'pay-$itemSeq-${ts.millisecondsSinceEpoch}',
      amountIdr: amountIdr,
      method: method,
      kind: kind,
      paidAt: ts,
      note: WorkshopValidators.sanitizeReceiptText(note, maxLength: 160),
    );

    final updatedOrders = List<ServiceOrder>.from(snapshot.orders);
    updatedOrders[orderIndex] = order.copyWith(
      payments: [...order.payments, entry],
      updatedAt: ts,
    );

    return snapshot.copyWith(orders: updatedOrders, nextItemSeq: itemSeq + 1);
  }

  static WorkshopSnapshot restockCatalogItem(
    WorkshopSnapshot snapshot, {
    required String catalogItemId,
    required int deltaQty,
  }) {
    if (deltaQty == 0) {
      throw const ValidationException(
        'Perubahan stok tidak boleh 0.',
        field: 'deltaQty',
      );
    }
    final idx = snapshot.catalog.indexWhere((c) => c.id == catalogItemId);
    if (idx < 0) {
      throw const ConflictException('Item katalog tidak ditemukan.');
    }
    final item = snapshot.catalog[idx];
    if (item.kind != CatalogKind.sparepart) {
      throw const ValidationException(
        'Penyesuaian stok hanya berlaku untuk sparepart.',
      );
    }
    final nextQty = item.stockQty + deltaQty;
    if (nextQty < 0) {
      throw ConflictException(
        'Stok ${item.name} tidak boleh menjadi negatif.',
        field: 'deltaQty',
      );
    }

    final updated = List<CatalogItem>.from(snapshot.catalog);
    updated[idx] = item.copyWith(stockQty: nextQty);
    return snapshot.copyWith(catalog: updated);
  }

  static WorkshopSnapshot upsertCatalogItem(
    WorkshopSnapshot snapshot, {
    String? id,
    required String sku,
    required String name,
    required CatalogKind kind,
    required String unit,
    required int priceIdr,
    required int stockQty,
    required int minStock,
    bool isActive = true,
  }) {
    final normalizedSku = WorkshopValidators.normalizeSku(sku);
    final cleanName = WorkshopValidators.requireNonBlank(
      name,
      'Nama item',
      field: 'name',
      maxLength: 120,
    );
    final cleanUnit = WorkshopValidators.requireNonBlank(
      unit,
      'Satuan',
      field: 'unit',
      maxLength: 24,
    );
    WorkshopValidators.requirePositiveInt(priceIdr, 'Harga', field: 'priceIdr');
    WorkshopValidators.requireNonNegativeInt(
      stockQty,
      'Stok awal',
      field: 'stockQty',
    );
    WorkshopValidators.requireNonNegativeInt(
      minStock,
      'Minimum stok',
      field: 'minStock',
    );

    final duplicateSku = snapshot.catalog.any(
      (c) => c.sku == normalizedSku && c.id != id,
    );
    if (duplicateSku) {
      throw ConflictException(
        'SKU $normalizedSku sudah terdaftar di katalog.',
        field: 'sku',
      );
    }

    final updated = List<CatalogItem>.from(snapshot.catalog);
    var nextSeq = snapshot.nextItemSeq;
    final effectiveStock = kind == CatalogKind.jasa ? 0 : stockQty;
    final effectiveMin = kind == CatalogKind.jasa ? 0 : minStock;

    if (id != null) {
      final idx = updated.indexWhere((c) => c.id == id);
      if (idx < 0) {
        throw const ConflictException('Item katalog tidak ditemukan.');
      }
      updated[idx] = updated[idx].copyWith(
        sku: normalizedSku,
        name: cleanName,
        kind: kind,
        unit: cleanUnit,
        priceIdr: priceIdr,
        stockQty: effectiveStock,
        minStock: effectiveMin,
        isActive: isActive,
      );
    } else {
      updated.add(
        CatalogItem(
          id: 'cat-$nextSeq',
          sku: normalizedSku,
          name: cleanName,
          kind: kind,
          unit: cleanUnit,
          priceIdr: priceIdr,
          stockQty: effectiveStock,
          minStock: effectiveMin,
          isActive: isActive,
        ),
      );
      nextSeq += 1;
    }
    return snapshot.copyWith(catalog: updated, nextItemSeq: nextSeq);
  }

  static CashRecap computeCashRecap(
    WorkshopSnapshot snapshot, {
    DateTime? forDate,
  }) {
    final byMethod = {for (final m in PaymentMethod.values) m: 0};
    var totalRevenue = 0;
    var receivables = 0;
    var unpaidCount = 0;

    bool matchesDay(DateTime paidAt) {
      if (forDate == null) return true;
      return paidAt.year == forDate.year &&
          paidAt.month == forDate.month &&
          paidAt.day == forDate.day;
    }

    for (final order in snapshot.orders) {
      if (order.status == OrderStatus.dibatalkan) {
        continue;
      }
      for (final payment in order.payments) {
        if (!matchesDay(payment.paidAt)) continue;
        byMethod[payment.method] =
            (byMethod[payment.method] ?? 0) + payment.amountIdr;
        totalRevenue += payment.amountIdr;
      }
      if (order.remainingIdr > 0) {
        receivables += order.remainingIdr;
        unpaidCount += 1;
      }
    }

    final lowStock = snapshot.catalog.where((c) => c.isLowStock).toList()
      ..sort((a, b) => a.stockQty.compareTo(b.stockQty));

    return CashRecap(
      totalRevenueIdr: totalRevenue,
      byMethod: byMethod,
      outstandingReceivablesIdr: receivables,
      unpaidOrderCount: unpaidCount,
      lowStockItems: lowStock,
    );
  }
}

class WhatsAppReceiptFormatter {
  static String format(ServiceOrder order, WorkshopSettings settings) {
    final buf = StringBuffer();
    final shopName = WorkshopValidators.sanitizeReceiptText(
      settings.workshopName,
    );
    final plate = WorkshopValidators.sanitizeReceiptText(order.plateNumber);
    final model = WorkshopValidators.sanitizeReceiptText(order.vehicleModel);
    final cust = WorkshopValidators.sanitizeReceiptText(order.customerName);

    buf.writeln('*NOTA SERVIS — $shopName*');
    buf.writeln('Kode WO: ${order.orderCode}');
    buf.writeln('Motor: $plate ($model)');
    buf.writeln('Pelanggan: $cust');
    buf.writeln('Odometer: ${formatNumber(order.odometerKm)} km');
    buf.writeln('Status: ${order.status.label}');
    buf.writeln('');
    buf.writeln('*Rincian Pekerjaan & Sparepart:*');
    if (order.items.isEmpty) {
      buf.writeln('- Belum ada item tercatat');
    } else {
      for (final item in order.items) {
        final name = WorkshopValidators.sanitizeReceiptText(item.nameSnapshot);
        buf.writeln(
          '- $name (${item.qty} ${item.unitSnapshot}) = ${formatIdr(item.subtotalIdr)}',
        );
      }
    }
    buf.writeln('');
    buf.writeln('Total Tagihan: *${formatIdr(order.totalIdr)}*');
    buf.writeln('Sudah Dibayar: ${formatIdr(order.paidIdr)}');
    if (order.remainingIdr > 0) {
      buf.writeln('Sisa Tagihan: *${formatIdr(order.remainingIdr)}*');
    } else if (order.items.isNotEmpty) {
      buf.writeln('Status Bayar: *LUNAS*');
    }

    final targetKm =
        order.nextServiceKm ??
        (order.odometerKm + settings.defaultNextServiceKm);
    buf.writeln('');
    buf.write('Pengingat Servis Berikutnya: *${formatNumber(targetKm)} km*');
    if (order.nextServiceDate != null) {
      buf.write(' atau tanggal ${formatDateDdMmYyyy(order.nextServiceDate!)}');
    }
    return buf.toString();
  }
}
