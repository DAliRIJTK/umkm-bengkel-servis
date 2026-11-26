import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:umkm_app/domain/order_state_machine.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

Future<void> showOrderDetailSheet(
  BuildContext context,
  WorkshopController controller,
  String orderId,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) =>
        _OrderDetailSheetBody(controller: controller, orderId: orderId),
  );
}

class _OrderDetailSheetBody extends StatefulWidget {
  const _OrderDetailSheetBody({
    required this.controller,
    required this.orderId,
  });

  final WorkshopController controller;
  final String orderId;

  @override
  State<_OrderDetailSheetBody> createState() => _OrderDetailSheetBodyState();
}

class _OrderDetailSheetBodyState extends State<_OrderDetailSheetBody> {
  String? _errorMessage;
  bool _isBusy = false;

  Future<void> _runMutation(Future<void> Function() action) async {
    setState(() {
      _errorMessage = null;
      _isBusy = true;
    });
    try {
      await action();
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleTransition(ServiceOrder order, OrderStatus next) async {
    if (next == OrderStatus.dibatalkan) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Batalkan Work Order?'),
          content: const SingleChildScrollView(
            child: Text(
              'Work order akan ditandai dibatalkan dan seluruh stok sparepart yang sudah terpakai akan dikembalikan ke katalog.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    await _runMutation(
      () => widget.controller.transitionOrderStatus(
        orderId: order.id,
        nextStatus: next,
      ),
    );
  }

  Future<void> _showAddItemDialog(ServiceOrder order) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _AddItemDialog(controller: widget.controller, orderId: order.id),
    );
  }

  Future<void> _showPaymentDialog(ServiceOrder order) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _RecordPaymentDialog(controller: widget.controller, order: order),
    );
  }

  Future<void> _copyReceipt(ServiceOrder order) async {
    final text = WhatsAppReceiptFormatter.format(
      order,
      widget.controller.snapshot.settings,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Nota WhatsApp disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final orders = widget.controller.snapshot.orders;
        final idx = orders.indexWhere((o) => o.id == widget.orderId);
        if (idx < 0) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: EmptyStateCard(
                icon: Icons.search_off_rounded,
                title: 'Work order tidak ditemukan',
                subtitle: 'Data work order mungkin sudah dihapus.',
                actionLabel: 'Tutup',
                onAction: () => Navigator.of(context).pop(),
              ),
            ),
          );
        }

        final order = orders[idx];
        final nextOptions = OrderStateMachine.nextOptions(order.status);
        final showPickupLockHint =
            nextOptions.contains(OrderStatus.diambil) && !order.canMarkPickedUp;

        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              order.plateNumber,
                              style: context.tabularText(
                                theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                monospace: true,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              order.orderCode,
                              style: context.tabularText(
                                theme.textTheme.labelMedium?.copyWith(
                                  color: colors.mutedForeground,
                                  fontWeight: FontWeight.w700,
                                ),
                                monospace: true,
                              ),
                            ),
                          ),
                          StatusPill.fromOrderStatus(context, order.status),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Tutup',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_errorMessage != null) ...[
                  InlineErrorBanner(message: _errorMessage!),
                  const SizedBox(height: 12),
                ],
                Card(
                  color: colors.surfaceContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _DetailInfoRow(
                          icon: Icons.two_wheeler_rounded,
                          label: 'Motor',
                          value: order.vehicleModel,
                        ),
                        const SizedBox(height: 8),
                        _DetailInfoRow(
                          icon: Icons.person_outline_rounded,
                          label: 'Pelanggan',
                          value:
                              '${order.customerName} (${order.customerPhone})',
                          tabular: true,
                        ),
                        const SizedBox(height: 8),
                        _DetailInfoRow(
                          icon: Icons.speed_rounded,
                          label: 'Odometer',
                          value: '${formatNumber(order.odometerKm)} km',
                          tabular: true,
                        ),
                        const SizedBox(height: 8),
                        _DetailInfoRow(
                          icon: Icons.engineering_outlined,
                          label: 'Mekanik',
                          value: order.mechanicName,
                        ),
                        const SizedBox(height: 8),
                        _DetailInfoRow(
                          icon: Icons.notes_rounded,
                          label: 'Keluhan',
                          value: order.complaint,
                        ),
                      ],
                    ),
                  ),
                ),
                if (order.nextServiceKm != null ||
                    order.nextServiceDate != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.infoBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.event_repeat_rounded,
                          size: 20,
                          color: colors.infoFg,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pengingat Servis Berikutnya',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.infoFg,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatNextServiceText(
                                  order.nextServiceKm,
                                  order.nextServiceDate,
                                ),
                                style: context.tabularText(
                                  theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.infoFg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (nextOptions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      'Ubah Status',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final next in nextOptions)
                        _buildTransitionButton(order, next),
                    ],
                  ),
                  if (showPickupLockHint) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.warningBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: colors.warningFg,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Lunasi sisa ${formatIdr(order.remainingIdr)} dan pastikan minimal 1 item untuk serah terima',
                              style: context.tabularText(
                                theme.textTheme.bodySmall?.copyWith(
                                  color: colors.warningFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Item Servis & Sparepart (${formatNumber(order.items.length)})',
                        style: context.tabularText(
                          theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: (order.status.isTerminal || _isBusy)
                          ? null
                          : () => _showAddItemDialog(order),
                      child: const Text('+ Tambah Item'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (order.items.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Belum ada item jasa atau sparepart.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  )
                else
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < order.items.length; i++) ...[
                          _OrderLineItemRow(
                            key: ValueKey(order.items[i].id),
                            item: order.items[i],
                            canDelete: !order.status.isTerminal && !_isBusy,
                            onDelete: () => _runMutation(
                              () => widget.controller.removeOrderLineItem(
                                orderId: order.id,
                                lineItemId: order.items[i].id,
                              ),
                            ),
                          ),
                          if (i < order.items.length - 1)
                            Divider(height: 1, color: colors.border),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                Semantics(
                  header: true,
                  child: Text(
                    'Ringkasan Pembayaran',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MoneyRow(label: 'Total', amountIdr: order.totalIdr),
                        const SizedBox(height: 6),
                        _MoneyRow(
                          label: 'Sudah Dibayar',
                          amountIdr: order.paidIdr,
                        ),
                        const SizedBox(height: 6),
                        Divider(height: 1, color: colors.border),
                        const SizedBox(height: 8),
                        _MoneyRow(
                          label: 'Sisa Tagihan',
                          amountIdr: order.remainingIdr,
                          emphasize: true,
                          highlightColor: order.isPaidOff
                              ? colors.successFg
                              : (order.remainingIdr > 0
                                    ? colors.warningFg
                                    : null),
                        ),
                        if (order.payments.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Divider(height: 1, color: colors.border),
                          const SizedBox(height: 10),
                          Text(
                            'Riwayat Pembayaran',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.mutedForeground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final payment in order.payments) ...[
                            _PaymentHistoryRow(
                              key: ValueKey(payment.id),
                              payment: payment,
                            ),
                            const SizedBox(height: 6),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed:
                          (!order.status.isTerminal &&
                              order.items.isNotEmpty &&
                              order.remainingIdr > 0 &&
                              !_isBusy)
                          ? () => _showPaymentDialog(order)
                          : null,
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Bayar Sisa / DP'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyReceipt(order),
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Salin Nota WA'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransitionButton(ServiceOrder order, OrderStatus next) {
    final isPickupLocked =
        next == OrderStatus.diambil && !order.canMarkPickedUp;

    if (isPickupLocked) {
      return FilledButton.icon(
        onPressed: null,
        icon: const Icon(Icons.lock_outline_rounded),
        label: Text(next.label),
      );
    }

    if (next == OrderStatus.dibatalkan) {
      return OutlinedButton.icon(
        onPressed: _isBusy ? null : () => _handleTransition(order, next),
        style: OutlinedButton.styleFrom(
          foregroundColor: context.wsColors.dangerFg,
        ),
        icon: const Icon(Icons.cancel_outlined),
        label: Text(next.label),
      );
    }

    if (next == OrderStatus.selesai || next == OrderStatus.diambil) {
      return FilledButton.icon(
        onPressed: _isBusy ? null : () => _handleTransition(order, next),
        icon: Icon(
          next == OrderStatus.diambil
              ? Icons.verified_rounded
              : Icons.check_circle_outline_rounded,
        ),
        label: Text(next.label),
      );
    }

    return OutlinedButton(
      onPressed: _isBusy ? null : () => _handleTransition(order, next),
      child: Text(next.label),
    );
  }

  String _formatNextServiceText(int? km, DateTime? date) {
    final parts = <String>[];
    if (km != null) {
      parts.add('${formatNumber(km)} km');
    }
    if (date != null) {
      parts.add(formatDateDdMmYyyy(date));
    }
    return parts.join(' atau ');
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final valueStyle = tabular
        ? context.tabularText(theme.textTheme.bodyMedium)
        : theme.textTheme.bodyMedium;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colors.mutedForeground),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
              Text(value, style: valueStyle),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrderLineItemRow extends StatelessWidget {
  const _OrderLineItemRow({
    super.key,
    required this.item,
    required this.canDelete,
    required this.onDelete,
  });

  final OrderLineItem item;
  final bool canDelete;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nameSnapshot,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      item.kindSnapshot.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                    Text(
                      '${formatNumber(item.qty)} ${item.unitSnapshot} × ${formatIdr(item.unitPriceIdr)}',
                      style: context.tabularText(
                        theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  formatIdr(item.subtotalIdr),
                  style: context.tabularText(
                    theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: canDelete ? onDelete : null,
            tooltip: 'Hapus ${item.nameSnapshot}',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.amountIdr,
    this.emphasize = false,
    this.highlightColor,
  });

  final String label;
  final int amountIdr;
  final bool emphasize;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final labelStyle = emphasize
        ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodyMedium?.copyWith(color: colors.mutedForeground);
    final amountStyle = context.tabularText(
      (emphasize ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)
          ?.copyWith(
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
            color: highlightColor,
          ),
    );

    return Row(
      children: [
        Expanded(child: Text(label, style: labelStyle)),
        const SizedBox(width: 8),
        Text(formatIdr(amountIdr), style: amountStyle),
      ],
    );
  }
}

class _PaymentHistoryRow extends StatelessWidget {
  const _PaymentHistoryRow({super.key, required this.payment});

  final PaymentEntry payment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final d = payment.paidAt;
    final timestamp =
        '${formatDateDdMmYyyy(d)} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${payment.kind.label} · ${payment.method.label}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                timestamp,
                style: context.tabularText(
                  theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ),
              if (payment.note.isNotEmpty)
                Text(
                  payment.note,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          formatIdr(payment.amountIdr),
          style: context.tabularText(
            theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _AddItemDialog extends StatefulWidget {
  const _AddItemDialog({required this.controller, required this.orderId});

  final WorkshopController controller;
  final String orderId;

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedCatalogId;
  late final TextEditingController _qtyController;
  int _qty = 1;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _qtyController = TextEditingController(text: '1');
    final active = widget.controller.snapshot.catalog
        .where((c) => c.isActive)
        .toList();
    if (active.isNotEmpty) {
      _selectedCatalogId = active.first.id;
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _setQty(int next) {
    final clamped = next < 1 ? 1 : next;
    setState(() {
      _qty = clamped;
      _qtyController.text = clamped.toString();
      _qtyController.selection = TextSelection.fromPosition(
        TextPosition(offset: _qtyController.text.length),
      );
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final selectedId = _selectedCatalogId;
    if (selectedId == null) {
      setState(() => _errorMessage = 'Pilih item katalog terlebih dahulu.');
      return;
    }
    final parsedQty = int.tryParse(_qtyController.text.trim()) ?? 0;
    setState(() {
      _errorMessage = null;
      _isSaving = true;
    });
    try {
      await widget.controller.addOrderLineItem(
        orderId: widget.orderId,
        catalogItemId: selectedId,
        qty: parsedQty,
      );
      if (mounted) Navigator.of(context).pop();
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Gagal menambahkan item: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final activeItems = widget.controller.snapshot.catalog
        .where((c) => c.isActive)
        .toList();

    return AlertDialog(
      title: const Text('Tambah Item'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  InlineErrorBanner(message: _errorMessage!),
                  const SizedBox(height: 12),
                ],
                if (activeItems.isEmpty)
                  Text(
                    'Belum ada item katalog aktif.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  )
                else
                  for (final item in activeItems) ...[
                    _CatalogPickerTile(
                      key: ValueKey(item.id),
                      item: item,
                      selected: _selectedCatalogId == item.id,
                      onTap: _isSaving
                          ? null
                          : () => setState(() => _selectedCatalogId = item.id),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 8),
                Text(
                  'Jumlah',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    IconButton.outlined(
                      onPressed: (!_isSaving && _qty > 1)
                          ? () => _setQty(_qty - 1)
                          : null,
                      tooltip: 'Kurangi jumlah',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        enabled: !_isSaving,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        textAlign: TextAlign.center,
                        style: context.tabularText(theme.textTheme.titleMedium),
                        decoration: const InputDecoration(
                          labelText: 'Jumlah',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        validator: (val) {
                          final parsed = int.tryParse((val ?? '').trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Minimal 1';
                          }
                          return null;
                        },
                        onChanged: (raw) {
                          final parsed = int.tryParse(raw.trim());
                          if (parsed != null) {
                            setState(() => _qty = parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      onPressed: _isSaving ? null : () => _setQty(_qty + 1),
                      tooltip: 'Tambah jumlah',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: (_isSaving || activeItems.isEmpty) ? null : _submit,
          child: Text(_isSaving ? 'Menyimpan...' : 'Tambahkan'),
        ),
      ],
    );
  }
}

class _CatalogPickerTile extends StatelessWidget {
  const _CatalogPickerTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final CatalogItem item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    return Card(
      color: selected ? colors.infoBg : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? colors.infoFg : colors.controlBorder,
          width: selected ? 1.8 : 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          selected: selected,
          inMutuallyExclusiveGroup: true,
          enabled: onTap != null,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: selected
                              ? colors.infoFg
                              : colors.mutedForeground,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          item.sku,
                          style: context.tabularText(
                            theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                        Text(
                          '${formatIdr(item.priceIdr)}/${item.unit}',
                          style: context.tabularText(
                            theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (item.kind == CatalogKind.sparepart)
                          Text(
                            'Stok: ${formatNumber(item.stockQty)}',
                            style: context.tabularText(
                              theme.textTheme.labelSmall?.copyWith(
                                color: item.isLowStock
                                    ? colors.warningFg
                                    : colors.mutedForeground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({required this.controller, required this.order});

  final WorkshopController controller;
  final ServiceOrder order;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _noteController = TextEditingController();
  PaymentMethod _method = PaymentMethod.tunai;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.order.remainingIdr.toString(),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    setState(() {
      _errorMessage = null;
      _isSaving = true;
    });
    try {
      await widget.controller.recordPayment(
        orderId: widget.order.id,
        amountIdr: amount,
        method: _method,
        note: _noteController.text,
      );
      if (mounted) Navigator.of(context).pop();
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Gagal mencatat pembayaran: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    return AlertDialog(
      title: const Text('Catat Pembayaran'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  InlineErrorBanner(message: _errorMessage!),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Sisa tagihan: ${formatIdr(widget.order.remainingIdr)}',
                  style: context.tabularText(
                    theme.textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _amountController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: context.tabularText(theme.textTheme.bodyLarge),
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                  ),
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Nominal harus lebih dari 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Metode Pembayaran',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final m in PaymentMethod.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: _method == m,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: _isSaving
                            ? null
                            : (_) => setState(() => _method = m),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  enabled: !_isSaving,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Contoh: DP awal / pelunasan kasir',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(_isSaving ? 'Menyimpan...' : 'Simpan Bayar'),
        ),
      ],
    );
  }
}
