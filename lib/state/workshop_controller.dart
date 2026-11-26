import 'package:flutter/material.dart';
import 'package:umkm_app/data/workshop_seed.dart';
import 'package:umkm_app/data/workshop_store.dart';
import 'package:umkm_app/domain/pin_crypto.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/domain/workshop_validators.dart';

class WorkshopController extends ChangeNotifier {
  WorkshopController({
    required this._store,
    PinRateLimiter? rateLimiter,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _rateLimiter = rateLimiter ?? PinRateLimiter(clock: clock);

  final WorkshopStore _store;
  final DateTime Function() _clock;
  final PinRateLimiter _rateLimiter;

  WorkshopSnapshot? _snapshot;
  Future<void> _pending = Future<void>.value();
  bool _isLoading = true;
  String? _loadError;
  bool _isAdminUnlocked = false;
  ThemeMode _themeMode = ThemeMode.light;
  OrderStatus? _statusFilter;
  String _searchQuery = '';

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  bool get isReady => _snapshot != null;
  bool get isAdminUnlocked => _isAdminUnlocked;
  ThemeMode get themeMode => _themeMode;
  OrderStatus? get statusFilter => _statusFilter;
  String get searchQuery => _searchQuery;

  int get pinAttemptsRemaining => _rateLimiter.attemptsRemaining;
  bool get isPinRateLimited => _rateLimiter.isLocked;
  int get pinLockRemainingSeconds => _rateLimiter.remainingSeconds;

  WorkshopSnapshot get snapshot {
    final current = _snapshot;
    if (current == null) {
      throw StateError('WorkshopController belum diinisialisasi.');
    }
    return current;
  }

  List<ServiceOrder> get filteredOrders {
    final query = _searchQuery.trim().toLowerCase();
    return snapshot.orders.where((o) {
      if (_statusFilter != null && o.status != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return o.plateNumber.toLowerCase().contains(query) ||
          o.orderCode.toLowerCase().contains(query) ||
          o.customerName.toLowerCase().contains(query) ||
          o.vehicleModel.toLowerCase().contains(query);
    }).toList();
  }

  Map<OrderStatus, int> get queueCounts {
    final counts = {for (final s in OrderStatus.values) s: 0};
    for (final order in snapshot.orders) {
      counts[order.status] = (counts[order.status] ?? 0) + 1;
    }
    return counts;
  }

  CashRecap get cashRecap => WorkshopLogic.computeCashRecap(snapshot);

  CashRecap cashRecapForDate(DateTime? date) =>
      WorkshopLogic.computeCashRecap(snapshot, forDate: date);

  DateTime get currentTime => _clock();

  List<CatalogItem> get lowStockItems => cashRecap.lowStockItems;

  Future<void> init() {
    return _enqueue(() async {
      _isLoading = true;
      _loadError = null;
      notifyListeners();
      try {
        final existing = await _store.load();
        if (existing != null) {
          _snapshot = existing;
        } else {
          final seeded = WorkshopSeed.createInitialSnapshot(now: _clock());
          await _store.save(seeded);
          _snapshot = seeded;
        }
      } on Object catch (e) {
        _loadError = 'Gagal membaca data lokal: $e';
      } finally {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  Future<void> resetToDemoSeed() {
    return _enqueue(() async {
      if (isReady) {
        _requireAdmin();
      }
      _isLoading = true;
      _loadError = null;
      notifyListeners();
      try {
        final seeded = WorkshopSeed.createInitialSnapshot(now: _clock());
        await _store.save(seeded);
        _snapshot = seeded;
        _rateLimiter.reset();
        _isAdminUnlocked = false;
      } on Object catch (e) {
        _loadError = 'Gagal membuat ulang data demo: $e';
      } finally {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setStatusFilter(OrderStatus? status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> unlockAdmin(String pin) {
    return _enqueue(() async {
      if (_rateLimiter.isLocked) {
        throw AuthException(
          'Terlalu banyak percobaan PIN salah. Tunggu ${_rateLimiter.remainingSeconds} detik.',
          field: 'pin',
        );
      }
      final settings = snapshot.settings;
      if (!PinCrypto.verifyPin(pin, settings.pinSalt, settings.pinHash)) {
        _rateLimiter.recordFailure();
        notifyListeners();
        if (_rateLimiter.isLocked) {
          throw AuthException(
            'PIN salah 5 kali. Terkunci sementara ${_rateLimiter.remainingSeconds} detik.',
            field: 'pin',
          );
        }
        throw AuthException(
          'PIN tidak sesuai (sisa ${_rateLimiter.attemptsRemaining} percobaan).',
          field: 'pin',
        );
      }
      _rateLimiter.reset();
      _isAdminUnlocked = true;
      notifyListeners();
    });
  }

  void lockAdmin() {
    if (!_isAdminUnlocked) return;
    _isAdminUnlocked = false;
    notifyListeners();
  }

  Future<void> changeAdminPin({
    required String currentPin,
    required String newPin,
  }) {
    return _enqueue(() async {
      _requireAdmin();
      if (_rateLimiter.isLocked) {
        throw AuthException(
          'Akses PIN terkunci sementara (${_rateLimiter.remainingSeconds} detik).',
          field: 'pin',
        );
      }
      final currentSettings = snapshot.settings;
      if (!PinCrypto.verifyPin(
        currentPin,
        currentSettings.pinSalt,
        currentSettings.pinHash,
      )) {
        _rateLimiter.recordFailure();
        notifyListeners();
        if (_rateLimiter.isLocked) {
          throw AuthException(
            'PIN salah 5 kali. Terkunci sementara ${_rateLimiter.remainingSeconds} detik.',
            field: 'currentPin',
          );
        }
        throw AuthException(
          'PIN lama tidak sesuai (sisa ${_rateLimiter.attemptsRemaining} percobaan).',
          field: 'currentPin',
        );
      }
      PinCrypto.validatePinFormat(newPin);
      final newSalt = PinCrypto.generateSaltHex();
      final newHash = PinCrypto.hashPin(newPin, newSalt);
      final next = snapshot.copyWith(
        settings: currentSettings.copyWith(pinSalt: newSalt, pinHash: newHash),
      );
      await _store.save(next);
      _snapshot = next;
      _rateLimiter.reset();
      notifyListeners();
    });
  }

  Future<void> updateWorkshopSettings({
    required String workshopName,
    required String workshopPhone,
    int? defaultNextServiceKm,
    int? defaultNextServiceDays,
  }) {
    return _enqueue(() async {
      _requireAdmin();
      final name = WorkshopValidators.requireNonBlank(
        workshopName,
        'Nama bengkel',
        field: 'workshopName',
        maxLength: 120,
      );
      final phone = WorkshopValidators.normalizePhone(workshopPhone);
      final km = WorkshopValidators.requirePositiveInt(
        defaultNextServiceKm ?? snapshot.settings.defaultNextServiceKm,
        'Interval km servis',
        field: 'defaultNextServiceKm',
      );
      final days = WorkshopValidators.requirePositiveInt(
        defaultNextServiceDays ?? snapshot.settings.defaultNextServiceDays,
        'Interval hari servis',
        field: 'defaultNextServiceDays',
      );

      final next = snapshot.copyWith(
        settings: snapshot.settings.copyWith(
          workshopName: name,
          workshopPhone: phone,
          defaultNextServiceKm: km,
          defaultNextServiceDays: days,
        ),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<ServiceOrder> createOrder({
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
  }) {
    return _enqueue(() async {
      final next = WorkshopLogic.createOrder(
        snapshot,
        plateNumber: plateNumber,
        vehicleModel: vehicleModel,
        customerName: customerName,
        customerPhone: customerPhone,
        odometerKm: odometerKm,
        complaint: complaint,
        mechanicName: mechanicName,
        initialItems: initialItems,
        initialDpIdr: initialDpIdr,
        dpMethod: dpMethod,
        now: _clock(),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
      return next.orders.first;
    });
  }

  Future<void> addOrderLineItem({
    required String orderId,
    required String catalogItemId,
    required int qty,
  }) {
    return _enqueue(() async {
      final next = WorkshopLogic.addLineItem(
        snapshot,
        orderId: orderId,
        catalogItemId: catalogItemId,
        qty: qty,
        now: _clock(),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<void> removeOrderLineItem({
    required String orderId,
    required String lineItemId,
  }) {
    return _enqueue(() async {
      final next = WorkshopLogic.removeLineItem(
        snapshot,
        orderId: orderId,
        lineItemId: lineItemId,
        now: _clock(),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<void> transitionOrderStatus({
    required String orderId,
    required OrderStatus nextStatus,
  }) {
    return _enqueue(() async {
      final next = WorkshopLogic.transitionOrderStatus(
        snapshot,
        orderId: orderId,
        nextStatus: nextStatus,
        now: _clock(),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<void> recordPayment({
    required String orderId,
    required int amountIdr,
    required PaymentMethod method,
    String note = '',
  }) {
    return _enqueue(() async {
      final next = WorkshopLogic.recordPayment(
        snapshot,
        orderId: orderId,
        amountIdr: amountIdr,
        method: method,
        note: note,
        now: _clock(),
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<void> restockItem({
    required String catalogItemId,
    required int deltaQty,
  }) {
    return _enqueue(() async {
      _requireAdmin();
      final next = WorkshopLogic.restockCatalogItem(
        snapshot,
        catalogItemId: catalogItemId,
        deltaQty: deltaQty,
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  Future<void> upsertCatalogItem({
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
    return _enqueue(() async {
      _requireAdmin();
      final next = WorkshopLogic.upsertCatalogItem(
        snapshot,
        id: id,
        sku: sku,
        name: name,
        kind: kind,
        unit: unit,
        priceIdr: priceIdr,
        stockQty: stockQty,
        minStock: minStock,
        isActive: isActive,
      );
      await _store.save(next);
      _snapshot = next;
      notifyListeners();
    });
  }

  void _requireAdmin() {
    if (!_isAdminUnlocked) {
      throw const AuthException(
        'Buka Mode Admin dengan PIN pemilik terlebih dahulu.',
      );
    }
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (_) {});
    return next;
  }
}
