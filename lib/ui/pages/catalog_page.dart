import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/pin_dialog.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

enum _CatalogFilter {
  semua('Semua'),
  menipis('Menipis'),
  sparepart('Sparepart'),
  jasa('Jasa');

  const _CatalogFilter(this.label);
  final String label;
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.controller});

  final WorkshopController controller;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  _CatalogFilter _filter = _CatalogFilter.semua;

  Future<bool> _ensureAdminUnlocked() async {
    if (widget.controller.isAdminUnlocked) return true;
    return showAdminPinDialog(context, widget.controller);
  }

  Future<void> _handleAddItem() async {
    final unlocked = await _ensureAdminUnlocked();
    if (!unlocked || !mounted) return;
    await _showCatalogItemDialog();
  }

  Future<void> _handleEditItem(CatalogItem item) async {
    final unlocked = await _ensureAdminUnlocked();
    if (!unlocked || !mounted) return;
    await _showCatalogItemDialog(existing: item);
  }

  Future<void> _handleRestockItem(CatalogItem item) async {
    final unlocked = await _ensureAdminUnlocked();
    if (!unlocked || !mounted) return;
    await _showRestockDialog(item);
  }

  Future<void> _showRestockDialog(CatalogItem item) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) =>
          _RestockDialog(controller: widget.controller, item: item),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${item.name} berhasil diperbarui.')),
      );
    }
  }

  Future<void> _showCatalogItemDialog({CatalogItem? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) =>
          _CatalogItemDialog(controller: widget.controller, existing: existing),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Item katalog baru berhasil ditambahkan.'
                : 'Item ${existing.name} berhasil diperbarui.',
          ),
        ),
      );
    }
  }

  List<CatalogItem> _filteredItems(List<CatalogItem> all) {
    return switch (_filter) {
      _CatalogFilter.semua => all,
      _CatalogFilter.menipis => all.where((item) => item.isLowStock).toList(),
      _CatalogFilter.sparepart =>
        all.where((item) => item.kind == CatalogKind.sparepart).toList(),
      _CatalogFilter.jasa =>
        all.where((item) => item.kind == CatalogKind.jasa).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final colors = context.wsColors;
        final textTheme = Theme.of(context).textTheme;
        final isUnlocked = widget.controller.isAdminUnlocked;
        final lowStockItems = widget.controller.lowStockItems;
        final allItems = widget.controller.snapshot.catalog;
        final visibleItems = _filteredItems(allItems);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _AdminStatusBanner(
              isUnlocked: isUnlocked,
              onUnlock: () => showAdminPinDialog(context, widget.controller),
              onLock: widget.controller.lockAdmin,
            ),
            if (lowStockItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              _LowStockWarningBanner(
                lowStockCount: lowStockItems.length,
                onFilterLowStock: () =>
                    setState(() => _filter = _CatalogFilter.menipis),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _CatalogFilter.values.map((filter) {
                    final selected = _filter == filter;
                    return ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: ChoiceChip(
                        label: Text(filter.label),
                        selected: selected,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    );
                  }).toList(),
                ),
                FilledButton.icon(
                  key: const Key('catalog_add_item_btn'),
                  onPressed: _handleAddItem,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('+ Tambah Item'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (visibleItems.isEmpty)
              EmptyStateCard(
                icon: Icons.inventory_2_outlined,
                title: 'Belum Ada Item Katalog',
                subtitle: _filter == _CatalogFilter.menipis
                    ? 'Semua sparepart saat ini berada pada batas stok aman.'
                    : 'Tidak ada item untuk filter ${_filter.label.toLowerCase()}.',
                actionLabel: _filter != _CatalogFilter.semua
                    ? 'Tampilkan Semua'
                    : null,
                onAction: _filter != _CatalogFilter.semua
                    ? () => setState(() => _filter = _CatalogFilter.semua)
                    : null,
              )
            else
              ...visibleItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _CatalogItemCard(
                    key: ValueKey(item.id),
                    item: item,
                    colors: colors,
                    textTheme: textTheme,
                    onRestock: item.kind == CatalogKind.sparepart
                        ? () => _handleRestockItem(item)
                        : null,
                    onEdit: () => _handleEditItem(item),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AdminStatusBanner extends StatelessWidget {
  const _AdminStatusBanner({
    required this.isUnlocked,
    required this.onUnlock,
    required this.onLock,
  });

  final bool isUnlocked;
  final VoidCallback onUnlock;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;
    final textTheme = Theme.of(context).textTheme;
    final bg = isUnlocked ? colors.successBg : colors.surfaceContainer;
    final fg = isUnlocked ? colors.successFg : colors.neutralFg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnlocked
              ? colors.successFg.withValues(alpha: 0.35)
              : colors.border,
          width: 1.2,
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isUnlocked
                    ? Icons.lock_open_rounded
                    : Icons.lock_outline_rounded,
                color: fg,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        isUnlocked
                            ? 'Mode Admin Terbuka'
                            : 'Mode Admin Terkunci',
                        style: textTheme.titleSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isUnlocked
                          ? 'Restock sparepart, tambah item, dan edit katalog aktif.'
                          : 'Masukkan PIN admin untuk restock atau mengubah katalog.',
                      style: textTheme.bodySmall?.copyWith(color: fg),
                    ),
                  ],
                ),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: isUnlocked ? onLock : onUnlock,
            style: OutlinedButton.styleFrom(
              foregroundColor: fg,
              side: BorderSide(color: fg, width: 1.4),
            ),
            child: Text(isUnlocked ? 'Kunci' : 'Buka Admin'),
          ),
        ],
      ),
    );
  }
}

class _LowStockWarningBanner extends StatelessWidget {
  const _LowStockWarningBanner({
    required this.lowStockCount,
    required this.onFilterLowStock,
  });

  final int lowStockCount;
  final VoidCallback onFilterLowStock;

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.warningBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.warningFg.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.warning_amber_rounded, color: colors.warningFg),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${formatNumber(lowStockCount)} sparepart stok menipis. Segera lakukan restock.',
              style: context.tabularText(
                textTheme.bodyMedium?.copyWith(
                  color: colors.warningFg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onFilterLowStock,
            child: Text(
              'Lihat',
              style: TextStyle(
                color: colors.warningFg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogItemCard extends StatelessWidget {
  const _CatalogItemCard({
    super.key,
    required this.item,
    required this.colors,
    required this.textTheme,
    required this.onEdit,
    this.onRestock,
  });

  final CatalogItem item;
  final WorkshopColors colors;
  final TextTheme textTheme;
  final VoidCallback? onRestock;
  final VoidCallback onEdit;

  StatusPill _buildStatusPill() {
    if (item.kind == CatalogKind.jasa) {
      return StatusPill(
        label: 'JASA',
        background: colors.infoBg,
        foreground: colors.infoFg,
        icon: Icons.build_outlined,
      );
    }
    final qtyText =
        '${formatNumber(item.stockQty)}/${formatNumber(item.minStock)}';
    if (item.isLowStock) {
      return StatusPill(
        label: 'MENIPIS $qtyText',
        background: colors.dangerBg,
        foreground: colors.dangerFg,
        icon: Icons.warning_amber_rounded,
      );
    }
    return StatusPill(
      label: 'AMAN $qtyText',
      background: colors.successBg,
      foreground: colors.successFg,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SKU: ${item.sku} • Satuan: ${item.unit}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusPill(),
              ],
            ),
            if (!item.isActive) ...[
              const SizedBox(height: 8),
              StatusPill(
                label: 'NONAKTIF',
                background: colors.neutralBg,
                foreground: colors.neutralFg,
                icon: Icons.visibility_off_outlined,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatIdr(item.priceIdr),
                  style: context.tabularText(
                    textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onRestock != null)
                      Semantics(
                        button: true,
                        label: 'Restock ${item.name}',
                        excludeSemantics: true,
                        child: OutlinedButton.icon(
                          key: Key('restock_${item.sku}'),
                          onPressed: onRestock,
                          icon: const Icon(Icons.add_box_outlined, size: 18),
                          label: const Text('+ Restock'),
                        ),
                      ),
                    Semantics(
                      button: true,
                      label: 'Edit ${item.name}',
                      excludeSemantics: true,
                      child: OutlinedButton.icon(
                        key: Key('edit_${item.sku}'),
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RestockDialog extends StatefulWidget {
  const _RestockDialog({required this.controller, required this.item});

  final WorkshopController controller;
  final CatalogItem item;

  @override
  State<_RestockDialog> createState() => _RestockDialogState();
}

class _RestockDialogState extends State<_RestockDialog> {
  final _formKey = GlobalKey<FormState>();
  final _deltaController = TextEditingController(text: '5');
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _deltaController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final delta = int.tryParse(_deltaController.text.trim());
    if (delta == null || delta == 0) {
      setState(() => _errorText = 'Masukkan angka perubahan stok selain 0.');
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.controller.restockItem(
        catalogItemId: widget.item.id,
        deltaQty: delta,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorText = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorText = 'Gagal menyimpan stok: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: const Text('Restock Sparepart'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.item.name,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'SKU ${widget.item.sku} • Stok saat ini: ${formatNumber(widget.item.stockQty)} ${widget.item.unit} (min ${formatNumber(widget.item.minStock)})',
                  style: context.tabularText(
                    textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [5, 10, 20].map((preset) {
                    return OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => setState(() {
                              _deltaController.text = '$preset';
                              _errorText = null;
                            }),
                      child: Text('+$preset'),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _deltaController,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^-?[0-9]*$')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Jumlah Tambah / Penyesuaian',
                    hintText: 'Contoh: 10 atau -2',
                    suffixText: widget.item.unit,
                    errorText: _errorText,
                  ),
                  validator: (val) {
                    final parsed = int.tryParse((val ?? '').trim());
                    if (parsed == null || parsed == 0) {
                      return 'Masukkan angka bulat selain 0.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _submitting ? null : _submit(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Menyimpan...' : 'Simpan Stok'),
        ),
      ],
    );
  }
}

class _CatalogItemDialog extends StatefulWidget {
  const _CatalogItemDialog({required this.controller, this.existing});

  final WorkshopController controller;
  final CatalogItem? existing;

  @override
  State<_CatalogItemDialog> createState() => _CatalogItemDialogState();
}

class _CatalogItemDialogState extends State<_CatalogItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _skuCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _minStockCtrl;
  late CatalogKind _kind;
  late bool _isActive;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _kind = item?.kind ?? CatalogKind.sparepart;
    _isActive = item?.isActive ?? true;
    _skuCtrl = TextEditingController(text: item?.sku ?? '');
    _nameCtrl = TextEditingController(text: item?.name ?? '');
    _unitCtrl = TextEditingController(
      text: item?.unit ?? (_kind == CatalogKind.sparepart ? 'pcs' : 'jasa'),
    );
    _priceCtrl = TextEditingController(
      text: item != null ? '${item.priceIdr}' : '',
    );
    _stockCtrl = TextEditingController(
      text: item != null ? '${item.stockQty}' : '0',
    );
    _minStockCtrl = TextEditingController(
      text: item != null ? '${item.minStock}' : '3',
    );
  }

  @override
  void dispose() {
    _skuCtrl.dispose();
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _minStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final price = int.tryParse(_priceCtrl.text.trim());
    final stock = _kind == CatalogKind.jasa
        ? 0
        : int.tryParse(_stockCtrl.text.trim());
    final minStock = _kind == CatalogKind.jasa
        ? 0
        : int.tryParse(_minStockCtrl.text.trim());

    if (price == null || stock == null || minStock == null) {
      setState(() => _errorText = 'Periksa kembali angka harga dan stok.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await widget.controller.upsertCatalogItem(
        id: widget.existing?.id,
        sku: _skuCtrl.text,
        name: _nameCtrl.text,
        kind: _kind,
        unit: _unitCtrl.text,
        priceIdr: price,
        stockQty: stock,
        minStock: minStock,
        isActive: _isActive,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorText = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorText = 'Gagal menyimpan item: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Item Katalog' : 'Tambah Item Katalog'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<CatalogKind>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: CatalogKind.sparepart,
                      label: Text('Sparepart'),
                    ),
                    ButtonSegment(value: CatalogKind.jasa, label: Text('Jasa')),
                  ],
                  selected: {_kind},
                  onSelectionChanged: _submitting
                      ? null
                      : (sel) => setState(() {
                          _kind = sel.first;
                          _errorText = null;
                        }),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _skuCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'SKU',
                    hintText: 'Misal: PART-OLI-01',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().length < 3) {
                      return 'SKU minimal 3 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Item',
                    hintText: 'Misal: Oli Mesin Matic 0.8L',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Nama item wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Satuan',
                    hintText: 'pcs, botol, jasa',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Satuan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Harga (Rp)',
                    prefixText: 'Rp ',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Harga harus lebih dari 0.';
                    }
                    return null;
                  },
                ),
                if (_kind == CatalogKind.sparepart) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Stok Saat Ini',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) {
                        return 'Stok >= 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _minStockCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Minimum Stok',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) {
                        return 'Min >= 0';
                      }
                      return null;
                    },
                  ),
                ],
                if (isEdit) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Item Aktif'),
                    subtitle: const Text('Tampilkan saat tambah item ke WO'),
                    value: _isActive,
                    onChanged: _submitting
                        ? null
                        : (v) => setState(() => _isActive = v),
                  ),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  InlineErrorBanner(message: _errorText!),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}
