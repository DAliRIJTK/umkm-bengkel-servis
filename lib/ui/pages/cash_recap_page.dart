import 'package:flutter/material.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/pin_dialog.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

class CashRecapPage extends StatefulWidget {
  const CashRecapPage({super.key, required this.controller});

  final WorkshopController controller;

  @override
  State<CashRecapPage> createState() => _CashRecapPageState();
}

class _CashRecapPageState extends State<CashRecapPage> {
  bool _todayOnly = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isAdminUnlocked) {
          return _AdminLockedView(controller: widget.controller);
        }

        final now = widget.controller.currentTime;
        final recap = _todayOnly
            ? widget.controller.cashRecapForDate(now)
            : widget.controller.cashRecap;
        final colors = context.wsColors;
        final textTheme = Theme.of(context).textTheme;
        final colorScheme = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Rekap Kas & Stok',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _todayOnly
                          ? 'Pemasukan aktif tanggal ${formatDateDdMmYyyy(now)}'
                          : 'Ringkasan pemasukan aktif dan belanja restock',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: widget.controller.lockAdmin,
                  icon: const Icon(Icons.lock_outline_rounded, size: 18),
                  label: const Text('Kunci Mode Admin'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment<bool>(value: false, label: Text('Semua Aktif')),
                ButtonSegment<bool>(value: true, label: Text('Hari Ini')),
              ],
              selected: {_todayOnly},
              onSelectionChanged: (sel) =>
                  setState(() => _todayOnly = sel.first),
            ),
            const SizedBox(height: 14),
            Card(
              color: colorScheme.primary,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          color: colorScheme.onPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _todayOnly
                                ? 'Omzet Masuk Hari Ini'
                                : 'Omzet Masuk Aktif',
                            style: textTheme.titleSmall?.copyWith(
                              color: colorScheme.onPrimary.withValues(
                                alpha: 0.9,
                              ),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formatIdr(recap.totalRevenueIdr),
                      style: context.tabularText(
                        textTheme.headlineMedium?.copyWith(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Akumulasi pembayaran DP & pelunasan dari WO aktif (tidak termasuk WO dibatalkan).',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _PaymentMethodBreakdown(
              byMethod: recap.byMethod,
              colors: colors,
              textTheme: textTheme,
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          color: colors.warningFg,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Piutang Work Order Aktif',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(
                          label: '${formatNumber(recap.unpaidOrderCount)} WO',
                          semanticLabel:
                              '${formatNumber(recap.unpaidOrderCount)} work order belum lunas',
                          background: recap.unpaidOrderCount > 0
                              ? colors.warningBg
                              : colors.successBg,
                          foreground: recap.unpaidOrderCount > 0
                              ? colors.warningFg
                              : colors.successFg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      formatIdr(recap.outstandingReceivablesIdr),
                      style: context.tabularText(
                        textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sisa tagihan dari ${formatNumber(recap.unpaidOrderCount)} work order belum lunas. Work order yang dibatalkan dikecualikan.',
                      style: context.tabularText(
                        textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Daftar Belanja Restock Prioritas',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (recap.lowStockItems.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  StatusPill(
                    label: '${formatNumber(recap.lowStockItems.length)} Item',
                    semanticLabel:
                        '${formatNumber(recap.lowStockItems.length)} sparepart stok menipis',
                    background: colors.dangerBg,
                    foreground: colors.dangerFg,
                    icon: Icons.warning_amber_rounded,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            if (recap.lowStockItems.isEmpty)
              const EmptyStateCard(
                icon: Icons.check_circle_outline_rounded,
                title: 'Semua Stok Sparepart Aman',
                subtitle:
                    'Tidak ada sparepart yang perlu diprioritaskan untuk belanja restock.',
              )
            else
              ...recap.lowStockItems.map(
                (item) => Padding(
                  key: ValueKey(item.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'SKU ${item.sku} • Sisa ${formatNumber(item.stockQty)} / min ${formatNumber(item.minStock)} ${item.unit}',
                                  style: context.tabularText(
                                    textTheme.bodySmall?.copyWith(
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Harga jual: ${formatIdr(item.priceIdr)}',
                                  style: context.tabularText(
                                    textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(
                            label:
                                'MENIPIS ${formatNumber(item.stockQty)}/${formatNumber(item.minStock)}',
                            background: colors.dangerBg,
                            foreground: colors.dangerFg,
                            icon: Icons.warning_amber_rounded,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AdminLockedView extends StatelessWidget {
  const _AdminLockedView({required this.controller});

  final WorkshopController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text(
                      'Mode Admin Terkunci',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rekap omzet kas harian, rincian metode bayar, dan daftar piutang work order dilindungi PIN pemilik.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('cash_recap_unlock_btn'),
                      onPressed: () => showAdminPinDialog(context, controller),
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Buka Mode Admin'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentMethodBreakdown extends StatelessWidget {
  const _PaymentMethodBreakdown({
    required this.byMethod,
    required this.colors,
    required this.textTheme,
  });

  final Map<PaymentMethod, int> byMethod;
  final WorkshopColors colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        label: PaymentMethod.tunai.label,
        amount: byMethod[PaymentMethod.tunai] ?? 0,
        icon: Icons.payments_outlined,
        bg: colors.successBg,
        fg: colors.successFg,
      ),
      (
        label: PaymentMethod.qris.label,
        amount: byMethod[PaymentMethod.qris] ?? 0,
        icon: Icons.qr_code_2_rounded,
        bg: colors.infoBg,
        fg: colors.infoFg,
      ),
      (
        label: PaymentMethod.transfer.label,
        amount: byMethod[PaymentMethod.transfer] ?? 0,
        icon: Icons.account_balance_outlined,
        bg: colors.tealBg,
        fg: colors.tealFg,
      ),
    ];

    return Column(
      children: items
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: entry.bg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(entry.icon, color: entry.fg),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.label,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          formatIdr(entry.amount),
                          textAlign: TextAlign.end,
                          style: context.tabularText(
                            textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
