import 'package:flutter/material.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

class QueuePage extends StatefulWidget {
  const QueuePage({
    super.key,
    required this.controller,
    required this.onCreateOrderTap,
    required this.onSelectOrder,
  });

  final WorkshopController controller;
  final VoidCallback onCreateOrderTap;
  final ValueChanged<ServiceOrder> onSelectOrder;

  static const List<OrderStatus> _kpiStatuses = [
    OrderStatus.antri,
    OrderStatus.dikerjakan,
    OrderStatus.menungguPart,
    OrderStatus.selesai,
  ];

  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends State<QueuePage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    widget.controller.setSearchQuery('');
    widget.controller.setStatusFilter(null);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final counts = widget.controller.queueCounts;
        final orders = widget.controller.filteredOrders;
        final activeFilter = widget.controller.statusFilter;
        final hasQuery = widget.controller.searchQuery.trim().isNotEmpty;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _KpiGrid(
              statuses: QueuePage._kpiStatuses,
              counts: counts,
              selectedStatus: activeFilter,
              onToggleStatus: (status) {
                widget.controller.setStatusFilter(
                  activeFilter == status ? null : status,
                );
              },
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('queue_search_field'),
              controller: _searchController,
              onChanged: widget.controller.setSearchQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Cari antrean servis',
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Plat nomor, kode WO, pelanggan, atau motor',
                suffixIcon: hasQuery
                    ? IconButton(
                        key: const Key('queue_search_clear'),
                        tooltip: 'Hapus pencarian',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          widget.controller.setSearchQuery('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: activeFilter == null,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => widget.controller.setStatusFilter(null),
                ),
                for (final status in OrderStatus.values)
                  ChoiceChip(
                    label: Text(status.label),
                    selected: activeFilter == status,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) {
                      widget.controller.setStatusFilter(
                        activeFilter == status ? null : status,
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (orders.isEmpty)
              EmptyStateCard(
                icon: Icons.two_wheeler_rounded,
                title: (activeFilter != null || hasQuery)
                    ? 'Tidak ada antrean yang cocok'
                    : 'Antrean servis masih kosong',
                subtitle: (activeFilter != null || hasQuery)
                    ? 'Ubah filter status atau kata kunci pencarian untuk melihat order lain.'
                    : 'Catat motor yang baru masuk agar mekanik dan kasir langsung terpantau.',
                actionLabel: (activeFilter != null || hasQuery)
                    ? 'Reset Pencarian & Filter'
                    : 'Tambah Servis Baru',
                onAction: (activeFilter != null || hasQuery)
                    ? _clearFilters
                    : widget.onCreateOrderTap,
              )
            else
              for (var i = 0; i < orders.length; i++) ...[
                _OrderQueueCard(
                  order: orders[i],
                  onTap: () => widget.onSelectOrder(orders[i]),
                ),
                if (i < orders.length - 1) const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.statuses,
    required this.counts,
    required this.selectedStatus,
    required this.onToggleStatus,
  });

  final List<OrderStatus> statuses;
  final Map<OrderStatus, int> counts;
  final OrderStatus? selectedStatus;
  final ValueChanged<OrderStatus> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _KpiTile(
                status: statuses[0],
                count: counts[statuses[0]] ?? 0,
                isSelected: selectedStatus == statuses[0],
                onTap: () => onToggleStatus(statuses[0]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                status: statuses[1],
                count: counts[statuses[1]] ?? 0,
                isSelected: selectedStatus == statuses[1],
                onTap: () => onToggleStatus(statuses[1]),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _KpiTile(
                status: statuses[2],
                count: counts[statuses[2]] ?? 0,
                isSelected: selectedStatus == statuses[2],
                onTap: () => onToggleStatus(statuses[2]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                status: statuses[3],
                count: counts[statuses[3]] ?? 0,
                isSelected: selectedStatus == statuses[3],
                onTap: () => onToggleStatus(statuses[3]),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.status,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final OrderStatus status;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final (bg, fg) = colors.statusColors(status);

    return Card(
      color: isSelected ? bg : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected ? fg : colors.border,
          width: isSelected ? 1.8 : 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: isSelected,
          label: '${status.label}: ${formatNumber(count)} motor',
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: fg,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              status.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: isSelected ? fg : colors.mutedForeground,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatNumber(count),
                        style: context.tabularText(
                          theme.textTheme.headlineSmall?.copyWith(
                            color: isSelected
                                ? fg
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderQueueCard extends StatelessWidget {
  const _OrderQueueCard({required this.order, required this.onTap});

  final ServiceOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    return Card(
      key: ValueKey(order.id),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          label:
              'Work order ${order.orderCode}, plat ${order.plateNumber}, ${order.vehicleModel}, status ${order.status.label}',
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                order.plateNumber,
                                style: context.tabularText(
                                  theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                  monospace: true,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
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
                            ],
                          ),
                          StatusPill.fromOrderStatus(context, order.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.two_wheeler_rounded,
                            size: 16,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              order.vehicleModel,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 16,
                                color: colors.mutedForeground,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  order.customerName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.speed_rounded,
                                size: 16,
                                color: colors.mutedForeground,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${formatNumber(order.odometerKm)} km',
                                style: context.tabularText(
                                  theme.textTheme.bodySmall?.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: colors.border),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${formatNumber(order.items.length)} item · ${formatIdr(order.totalIdr)}',
                            style: context.tabularText(
                              theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _PaymentStatusBadge(order: order),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentStatusBadge extends StatelessWidget {
  const _PaymentStatusBadge({required this.order});

  final ServiceOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;

    final String label;
    final Color bg;
    final Color fg;
    final IconData icon;

    if (order.isPaidOff) {
      label = 'Lunas';
      bg = colors.successBg;
      fg = colors.successFg;
      icon = Icons.check_circle_outline_rounded;
    } else if (order.items.isNotEmpty && order.remainingIdr > 0) {
      label = 'Sisa ${formatIdr(order.remainingIdr)}';
      bg = colors.warningBg;
      fg = colors.warningFg;
      icon = Icons.payments_outlined;
    } else {
      label = 'Belum ada item';
      bg = colors.neutralBg;
      fg = colors.neutralFg;
      icon = Icons.receipt_long_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: context.tabularText(
                theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
