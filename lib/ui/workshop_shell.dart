import 'package:flutter/material.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/pages/cash_recap_page.dart';
import 'package:umkm_app/ui/pages/catalog_page.dart';
import 'package:umkm_app/ui/pages/new_order_sheet.dart';
import 'package:umkm_app/ui/pages/order_detail_sheet.dart';
import 'package:umkm_app/ui/pages/queue_page.dart';
import 'package:umkm_app/ui/pages/settings_page.dart';
import 'package:umkm_app/ui/widgets/pin_dialog.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

class WorkshopShell extends StatefulWidget {
  const WorkshopShell({super.key, required this.controller});

  final WorkshopController controller;

  @override
  State<WorkshopShell> createState() => _WorkshopShellState();
}

class _WorkshopShellState extends State<WorkshopShell> {
  int _selectedIndex = 0;

  Future<void> _openCreateOrder() async {
    final created = await showNewOrderSheet(context, widget.controller);
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Work order ${created.orderCode} (${created.plateNumber}) masuk antrean.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleAdminSession() async {
    if (widget.controller.isAdminUnlocked) {
      widget.controller.lockAdmin();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Mode Admin dikunci.')));
      }
      return;
    }
    final unlocked = await showAdminPinDialog(context, widget.controller);
    if (unlocked && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mode Admin aktif.')));
    }
  }

  void _toggleLightDark(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    widget.controller.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isReady) {
          final loadError = widget.controller.loadError;
          if (loadError != null) {
            return Scaffold(
              appBar: AppBar(title: const Text('BengkelKu')),
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: EmptyStateCard(
                        icon: Icons.error_outline_rounded,
                        title: 'Data Lokal Tidak Dapat Dibaca',
                        subtitle: loadError,
                        actionLabel: 'Reset ke Data Demo',
                        onAction: widget.controller.resetToDemoSeed,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final settings = widget.controller.snapshot.settings;
        final lowCount = widget.controller.lowStockItems.length;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final colors = context.wsColors;

        final body = switch (_selectedIndex) {
          0 => QueuePage(
            controller: widget.controller,
            onCreateOrderTap: _openCreateOrder,
            onSelectOrder: (order) =>
                showOrderDetailSheet(context, widget.controller, order.id),
          ),
          1 => CatalogPage(controller: widget.controller),
          2 => CashRecapPage(controller: widget.controller),
          _ => SettingsPage(controller: widget.controller),
        };

        final destinations = <NavigationDestination>[
          const NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Antrean',
          ),
          NavigationDestination(
            icon: Semantics(
              label: lowCount > 0
                  ? 'Sparepart, $lowCount stok menipis'
                  : 'Sparepart',
              excludeSemantics: true,
              child: Badge(
                isLabelVisible: lowCount > 0,
                label: Text('$lowCount'),
                child: const Icon(Icons.inventory_2_outlined),
              ),
            ),
            selectedIcon: Semantics(
              label: lowCount > 0
                  ? 'Sparepart, $lowCount stok menipis'
                  : 'Sparepart',
              excludeSemantics: true,
              child: Badge(
                isLabelVisible: lowCount > 0,
                label: Text('$lowCount'),
                child: const Icon(Icons.inventory_2_rounded),
              ),
            ),
            label: 'Sparepart',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Kas & Admin',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Setelan',
          ),
        ];

        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail = constraints.maxWidth >= 600;
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  settings.workshopName,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: [
                  IconButton(
                    key: const Key('theme_toggle_btn'),
                    tooltip: isDark
                        ? 'Ganti ke Mode Terang'
                        : 'Ganti ke Mode Gelap',
                    onPressed: () => _toggleLightDark(context),
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: MergeSemantics(
                      child: Semantics(
                        label: widget.controller.isAdminUnlocked
                            ? 'Mode Admin aktif, ketuk untuk mengunci'
                            : 'Mode Admin terkunci, ketuk untuk membuka dengan PIN',
                        child: Builder(
                          builder: (btnCtx) {
                            final appBarFg =
                                Theme.of(btnCtx).appBarTheme.foregroundColor ??
                                Theme.of(btnCtx).colorScheme.onPrimary;
                            return TextButton.icon(
                              key: const Key('appbar_admin_btn'),
                              onPressed: _toggleAdminSession,
                              style: TextButton.styleFrom(
                                foregroundColor: appBarFg,
                                backgroundColor:
                                    widget.controller.isAdminUnlocked
                                    ? colors.successFg.withValues(alpha: 0.25)
                                    : appBarFg.withValues(alpha: 0.14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              icon: Icon(
                                widget.controller.isAdminUnlocked
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_outline_rounded,
                                size: 18,
                              ),
                              label: ExcludeSemantics(
                                child: Text(
                                  widget.controller.isAdminUnlocked
                                      ? 'Admin'
                                      : 'Kunci',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: SafeArea(
                child: useRail
                    ? Row(
                        children: [
                          NavigationRail(
                            selectedIndex: _selectedIndex,
                            onDestinationSelected: (idx) =>
                                setState(() => _selectedIndex = idx),
                            labelType: NavigationRailLabelType.all,
                            destinations: [
                              const NavigationRailDestination(
                                icon: Icon(Icons.assignment_outlined),
                                selectedIcon: Icon(Icons.assignment_rounded),
                                label: Text('Antrean'),
                              ),
                              NavigationRailDestination(
                                icon: Semantics(
                                  label: lowCount > 0
                                      ? 'Sparepart, $lowCount stok menipis'
                                      : 'Sparepart',
                                  excludeSemantics: true,
                                  child: Badge(
                                    isLabelVisible: lowCount > 0,
                                    label: Text('$lowCount'),
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                    ),
                                  ),
                                ),
                                selectedIcon: Semantics(
                                  label: lowCount > 0
                                      ? 'Sparepart, $lowCount stok menipis'
                                      : 'Sparepart',
                                  excludeSemantics: true,
                                  child: Badge(
                                    isLabelVisible: lowCount > 0,
                                    label: Text('$lowCount'),
                                    child: const Icon(
                                      Icons.inventory_2_rounded,
                                    ),
                                  ),
                                ),
                                label: const Text('Sparepart'),
                              ),
                              const NavigationRailDestination(
                                icon: Icon(
                                  Icons.account_balance_wallet_outlined,
                                ),
                                selectedIcon: Icon(
                                  Icons.account_balance_wallet_rounded,
                                ),
                                label: Text('Kas & Admin'),
                              ),
                              const NavigationRailDestination(
                                icon: Icon(Icons.settings_outlined),
                                selectedIcon: Icon(Icons.settings_rounded),
                                label: Text('Setelan'),
                              ),
                            ],
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(child: body),
                        ],
                      )
                    : body,
              ),
              floatingActionButton: _selectedIndex == 0
                  ? FloatingActionButton.extended(
                      key: const Key('fab_new_order'),
                      onPressed: _openCreateOrder,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Daftar Motor'),
                    )
                  : null,
              bottomNavigationBar: useRail
                  ? null
                  : NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (idx) =>
                          setState(() => _selectedIndex = idx),
                      destinations: destinations,
                    ),
            );
          },
        );
      },
    );
  }
}
