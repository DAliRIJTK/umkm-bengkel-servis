enum CatalogKind {
  jasa('JASA', 'Jasa'),
  sparepart('SPAREPART', 'Sparepart');

  const CatalogKind(this.code, this.label);
  final String code;
  final String label;

  static CatalogKind fromCode(String raw) => values.firstWhere(
        (v) => v.code == raw,
        orElse: () => throw FormatException('Unknown CatalogKind: $raw'),
      );
}

enum OrderStatus {
  antri('ANTRI', 'Antri'),
  dikerjakan('DIKERJAKAN', 'Dikerjakan'),
  menungguPart('MENUNGGU_PART', 'Menunggu Part'),
  selesai('SELESAI', 'Selesai'),
  diambil('DIAMBIL', 'Diambil'),
  dibatalkan('DIBATALKAN', 'Dibatalkan');

  const OrderStatus(this.code, this.label);
  final String code;
  final String label;

  bool get isTerminal => this == diambil || this == dibatalkan;
  bool get isActiveQueue => !isTerminal;

  static OrderStatus fromCode(String raw) => values.firstWhere(
        (v) => v.code == raw,
        orElse: () => throw FormatException('Unknown OrderStatus: $raw'),
      );
}

enum PaymentMethod {
  tunai('TUNAI', 'Tunai'),
  qris('QRIS', 'QRIS'),
  transfer('TRANSFER', 'Transfer');

  const PaymentMethod(this.code, this.label);
  final String code;
  final String label;

  static PaymentMethod fromCode(String raw) => values.firstWhere(
        (v) => v.code == raw,
        orElse: () => throw FormatException('Unknown PaymentMethod: $raw'),
      );
}

enum PaymentKind {
  dp('DP', 'DP'),
  pelunasan('PELUNASAN', 'Pelunasan');

  const PaymentKind(this.code, this.label);
  final String code;
  final String label;

  static PaymentKind fromCode(String raw) => values.firstWhere(
        (v) => v.code == raw,
        orElse: () => throw FormatException('Unknown PaymentKind: $raw'),
      );
}

class WorkshopSettings {
  const WorkshopSettings({
    required this.id,
    required this.workshopName,
    required this.workshopPhone,
    required this.pinSalt,
    required this.pinHash,
    this.defaultNextServiceKm = 2000,
    this.defaultNextServiceDays = 60,
  });

  final String id;
  final String workshopName;
  final String workshopPhone;
  final String pinSalt;
  final String pinHash;
  final int defaultNextServiceKm;
  final int defaultNextServiceDays;

  WorkshopSettings copyWith({
    String? workshopName,
    String? workshopPhone,
    String? pinSalt,
    String? pinHash,
    int? defaultNextServiceKm,
    int? defaultNextServiceDays,
  }) =>
      WorkshopSettings(
        id: id,
        workshopName: workshopName ?? this.workshopName,
        workshopPhone: workshopPhone ?? this.workshopPhone,
        pinSalt: pinSalt ?? this.pinSalt,
        pinHash: pinHash ?? this.pinHash,
        defaultNextServiceKm: defaultNextServiceKm ?? this.defaultNextServiceKm,
        defaultNextServiceDays:
            defaultNextServiceDays ?? this.defaultNextServiceDays,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'workshop_name': workshopName,
        'workshop_phone': workshopPhone,
        'pin_salt': pinSalt,
        'pin_hash': pinHash,
        'default_next_service_km': defaultNextServiceKm,
        'default_next_service_days': defaultNextServiceDays,
      };

  factory WorkshopSettings.fromJson(Map<String, dynamic> json) =>
      WorkshopSettings(
        id: json['id'] as String,
        workshopName: json['workshop_name'] as String,
        workshopPhone: json['workshop_phone'] as String,
        pinSalt: json['pin_salt'] as String,
        pinHash: json['pin_hash'] as String,
        defaultNextServiceKm:
            (json['default_next_service_km'] as num?)?.toInt() ?? 2000,
        defaultNextServiceDays:
            (json['default_next_service_days'] as num?)?.toInt() ?? 60,
      );
}

class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.kind,
    required this.unit,
    required this.priceIdr,
    required this.stockQty,
    required this.minStock,
    this.isActive = true,
  });

  final String id;
  final String sku;
  final String name;
  final CatalogKind kind;
  final String unit;
  final int priceIdr;
  final int stockQty;
  final int minStock;
  final bool isActive;

  bool get isLowStock =>
      isActive && kind == CatalogKind.sparepart && stockQty <= minStock;

  CatalogItem copyWith({
    String? sku,
    String? name,
    CatalogKind? kind,
    String? unit,
    int? priceIdr,
    int? stockQty,
    int? minStock,
    bool? isActive,
  }) =>
      CatalogItem(
        id: id,
        sku: sku ?? this.sku,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        unit: unit ?? this.unit,
        priceIdr: priceIdr ?? this.priceIdr,
        stockQty: stockQty ?? this.stockQty,
        minStock: minStock ?? this.minStock,
        isActive: isActive ?? this.isActive,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sku': sku,
        'name': name,
        'kind': kind.code,
        'unit': unit,
        'price_idr': priceIdr,
        'stock_qty': stockQty,
        'min_stock': minStock,
        'is_active': isActive,
      };

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
        id: json['id'] as String,
        sku: json['sku'] as String,
        name: json['name'] as String,
        kind: CatalogKind.fromCode(json['kind'] as String),
        unit: json['unit'] as String,
        priceIdr: (json['price_idr'] as num).toInt(),
        stockQty: (json['stock_qty'] as num).toInt(),
        minStock: (json['min_stock'] as num).toInt(),
        isActive: json['is_active'] as bool? ?? true,
      );
}

class OrderLineItem {
  const OrderLineItem({
    required this.id,
    required this.catalogItemId,
    required this.skuSnapshot,
    required this.nameSnapshot,
    required this.kindSnapshot,
    required this.unitSnapshot,
    required this.qty,
    required this.unitPriceIdr,
  });

  final String id;
  final String catalogItemId;
  final String skuSnapshot;
  final String nameSnapshot;
  final CatalogKind kindSnapshot;
  final String unitSnapshot;
  final int qty;
  final int unitPriceIdr;

  int get subtotalIdr => qty * unitPriceIdr;

  Map<String, dynamic> toJson() => {
        'id': id,
        'catalog_item_id': catalogItemId,
        'sku_snapshot': skuSnapshot,
        'name_snapshot': nameSnapshot,
        'kind_snapshot': kindSnapshot.code,
        'unit_snapshot': unitSnapshot,
        'qty': qty,
        'unit_price_idr': unitPriceIdr,
        'subtotal_idr': subtotalIdr,
      };

  factory OrderLineItem.fromJson(Map<String, dynamic> json) => OrderLineItem(
        id: json['id'] as String,
        catalogItemId: json['catalog_item_id'] as String,
        skuSnapshot: json['sku_snapshot'] as String,
        nameSnapshot: json['name_snapshot'] as String,
        kindSnapshot: CatalogKind.fromCode(json['kind_snapshot'] as String),
        unitSnapshot: json['unit_snapshot'] as String,
        qty: (json['qty'] as num).toInt(),
        unitPriceIdr: (json['unit_price_idr'] as num).toInt(),
      );
}

class PaymentEntry {
  const PaymentEntry({
    required this.id,
    required this.amountIdr,
    required this.method,
    required this.kind,
    required this.paidAt,
    this.note = '',
  });

  final String id;
  final int amountIdr;
  final PaymentMethod method;
  final PaymentKind kind;
  final DateTime paidAt;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount_idr': amountIdr,
        'method': method.code,
        'kind': kind.code,
        'paid_at': paidAt.toIso8601String(),
        'note': note,
      };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) => PaymentEntry(
        id: json['id'] as String,
        amountIdr: (json['amount_idr'] as num).toInt(),
        method: PaymentMethod.fromCode(json['method'] as String),
        kind: PaymentKind.fromCode(json['kind'] as String),
        paidAt: DateTime.parse(json['paid_at'] as String),
        note: json['note'] as String? ?? '',
      );
}

class ServiceOrder {
  const ServiceOrder({
    required this.id,
    required this.orderCode,
    required this.plateNumber,
    required this.vehicleModel,
    required this.customerName,
    required this.customerPhone,
    required this.odometerKm,
    required this.complaint,
    required this.mechanicName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
    this.payments = const [],
    this.nextServiceKm,
    this.nextServiceDate,
    this.completedAt,
  });

  final String id;
  final String orderCode;
  final String plateNumber;
  final String vehicleModel;
  final String customerName;
  final String customerPhone;
  final int odometerKm;
  final String complaint;
  final String mechanicName;
  final OrderStatus status;
  final List<OrderLineItem> items;
  final List<PaymentEntry> payments;
  final int? nextServiceKm;
  final DateTime? nextServiceDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  int get totalIdr => items.fold<int>(0, (sum, item) => sum + item.subtotalIdr);
  int get paidIdr => payments.fold<int>(0, (sum, p) => sum + p.amountIdr);
  int get remainingIdr {
    final rem = totalIdr - paidIdr;
    return rem < 0 ? 0 : rem;
  }

  bool get isPaidOff => items.isNotEmpty && remainingIdr == 0;
  bool get canMarkPickedUp => status == OrderStatus.selesai && isPaidOff;

  ServiceOrder copyWith({
    OrderStatus? status,
    List<OrderLineItem>? items,
    List<PaymentEntry>? payments,
    int? nextServiceKm,
    DateTime? nextServiceDate,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletion = false,
  }) =>
      ServiceOrder(
        id: id,
        orderCode: orderCode,
        plateNumber: plateNumber,
        vehicleModel: vehicleModel,
        customerName: customerName,
        customerPhone: customerPhone,
        odometerKm: odometerKm,
        complaint: complaint,
        mechanicName: mechanicName,
        status: status ?? this.status,
        items: items ?? this.items,
        payments: payments ?? this.payments,
        nextServiceKm:
            clearCompletion ? null : (nextServiceKm ?? this.nextServiceKm),
        nextServiceDate:
            clearCompletion ? null : (nextServiceDate ?? this.nextServiceDate),
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        completedAt: clearCompletion ? null : (completedAt ?? this.completedAt),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_code': orderCode,
        'plate_number': plateNumber,
        'vehicle_model': vehicleModel,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'odometer_km': odometerKm,
        'complaint': complaint,
        'mechanic_name': mechanicName,
        'status': status.code,
        'items': items.map((e) => e.toJson()).toList(),
        'payments': payments.map((e) => e.toJson()).toList(),
        'next_service_km': nextServiceKm,
        'next_service_date': nextServiceDate?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
      };

  factory ServiceOrder.fromJson(Map<String, dynamic> json) => ServiceOrder(
        id: json['id'] as String,
        orderCode: json['order_code'] as String,
        plateNumber: json['plate_number'] as String,
        vehicleModel: json['vehicle_model'] as String,
        customerName: json['customer_name'] as String,
        customerPhone: json['customer_phone'] as String,
        odometerKm: (json['odometer_km'] as num).toInt(),
        complaint: json['complaint'] as String,
        mechanicName: json['mechanic_name'] as String,
        status: OrderStatus.fromCode(json['status'] as String),
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((e) => OrderLineItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        payments: (json['payments'] as List<dynamic>? ?? const [])
            .map((e) => PaymentEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        nextServiceKm: (json['next_service_km'] as num?)?.toInt(),
        nextServiceDate: json['next_service_date'] != null
            ? DateTime.parse(json['next_service_date'] as String)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        completedAt: json['completed_at'] != null
            ? DateTime.parse(json['completed_at'] as String)
            : null,
      );
}

class WorkshopSnapshot {
  const WorkshopSnapshot({
    this.schemaVersion = 1,
    required this.settings,
    required this.catalog,
    required this.orders,
    required this.nextOrderSeq,
    required this.nextItemSeq,
  });

  final int schemaVersion;
  final WorkshopSettings settings;
  final List<CatalogItem> catalog;
  final List<ServiceOrder> orders;
  final int nextOrderSeq;
  final int nextItemSeq;

  WorkshopSnapshot copyWith({
    WorkshopSettings? settings,
    List<CatalogItem>? catalog,
    List<ServiceOrder>? orders,
    int? nextOrderSeq,
    int? nextItemSeq,
  }) =>
      WorkshopSnapshot(
        schemaVersion: schemaVersion,
        settings: settings ?? this.settings,
        catalog: catalog ?? this.catalog,
        orders: orders ?? this.orders,
        nextOrderSeq: nextOrderSeq ?? this.nextOrderSeq,
        nextItemSeq: nextItemSeq ?? this.nextItemSeq,
      );

  Map<String, dynamic> toJson() => {
        'schema_version': schemaVersion,
        'settings': settings.toJson(),
        'catalog': catalog.map((e) => e.toJson()).toList(),
        'orders': orders.map((e) => e.toJson()).toList(),
        'next_order_seq': nextOrderSeq,
        'next_item_seq': nextItemSeq,
      };

  factory WorkshopSnapshot.fromJson(Map<String, dynamic> json) =>
      WorkshopSnapshot(
        schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 1,
        settings: WorkshopSettings.fromJson(
          json['settings'] as Map<String, dynamic>,
        ),
        catalog: (json['catalog'] as List<dynamic>)
            .map((e) => CatalogItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        orders: (json['orders'] as List<dynamic>)
            .map((e) => ServiceOrder.fromJson(e as Map<String, dynamic>))
            .toList(),
        nextOrderSeq: (json['next_order_seq'] as num?)?.toInt() ?? 1,
        nextItemSeq: (json['next_item_seq'] as num?)?.toInt() ?? 1,
      );
}

class CashRecap {
  const CashRecap({
    required this.totalRevenueIdr,
    required this.byMethod,
    required this.outstandingReceivablesIdr,
    required this.unpaidOrderCount,
    required this.lowStockItems,
  });

  final int totalRevenueIdr;
  final Map<PaymentMethod, int> byMethod;
  final int outstandingReceivablesIdr;
  final int unpaidOrderCount;
  final List<CatalogItem> lowStockItems;
}
