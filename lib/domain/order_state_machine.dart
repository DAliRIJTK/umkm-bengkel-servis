import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_models.dart';

class OrderStateMachine {
  static const Map<OrderStatus, List<OrderStatus>> allowedTransitions = {
    OrderStatus.antri: [
      OrderStatus.dikerjakan,
      OrderStatus.menungguPart,
      OrderStatus.dibatalkan,
    ],
    OrderStatus.dikerjakan: [
      OrderStatus.menungguPart,
      OrderStatus.selesai,
      OrderStatus.dibatalkan,
    ],
    OrderStatus.menungguPart: [
      OrderStatus.dikerjakan,
      OrderStatus.selesai,
      OrderStatus.dibatalkan,
    ],
    OrderStatus.selesai: [
      OrderStatus.diambil,
      OrderStatus.dikerjakan,
      OrderStatus.dibatalkan,
    ],
    OrderStatus.diambil: [],
    OrderStatus.dibatalkan: [],
  };

  static List<OrderStatus> nextOptions(OrderStatus current) =>
      allowedTransitions[current] ?? const [];

  static void validateTransition(ServiceOrder order, OrderStatus target) {
    if (order.status == target) {
      throw ConflictException('Work order sudah berstatus ${target.label}.');
    }
    final allowed = allowedTransitions[order.status] ?? const [];
    if (!allowed.contains(target)) {
      throw ConflictException(
        'Transisi dari ${order.status.label} ke ${target.label} tidak diizinkan.',
      );
    }
    if (target == OrderStatus.diambil) {
      if (order.items.isEmpty) {
        throw const ConflictException(
          'Tambahkan minimal 1 item jasa atau sparepart sebelum menyerahkan motor.',
        );
      }
      if (order.remainingIdr > 0) {
        throw ConflictException(
          'Sisa tagihan Rp ${order.remainingIdr} harus dilunasi sebelum status Diambil.',
        );
      }
    }
  }
}
