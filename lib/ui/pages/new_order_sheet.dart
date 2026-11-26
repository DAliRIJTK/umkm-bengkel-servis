import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

Future<ServiceOrder?> showNewOrderSheet(
  BuildContext context,
  WorkshopController controller,
) {
  return showModalBottomSheet<ServiceOrder>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _NewOrderSheetBody(controller: controller),
  );
}

class _NewOrderSheetBody extends StatefulWidget {
  const _NewOrderSheetBody({required this.controller});

  final WorkshopController controller;

  @override
  State<_NewOrderSheetBody> createState() => _NewOrderSheetBodyState();
}

class _NewOrderSheetBodyState extends State<_NewOrderSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _plateController = TextEditingController();
  final _modelController = TextEditingController();
  final _customerController = TextEditingController();
  final _phoneController = TextEditingController();
  final _odometerController = TextEditingController();
  final _mechanicController = TextEditingController(text: 'Bang Hendra');
  final _complaintController = TextEditingController();
  final _dpController = TextEditingController();

  final Set<String> _selectedCatalogIds = <String>{};
  PaymentMethod _dpMethod = PaymentMethod.tunai;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _plateController.dispose();
    _modelController.dispose();
    _customerController.dispose();
    _phoneController.dispose();
    _odometerController.dispose();
    _mechanicController.dispose();
    _complaintController.dispose();
    _dpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final odometer = int.tryParse(_odometerController.text.trim());
    if (odometer == null) {
      setState(() => _errorMessage = 'Odometer harus berupa angka bulat.');
      return;
    }

    final dpText = _dpController.text.trim();
    final dpAmount = dpText.isEmpty ? 0 : (int.tryParse(dpText) ?? -1);
    if (dpAmount < 0) {
      setState(() => _errorMessage = 'Nominal DP harus berupa angka >= 0.');
      return;
    }

    final initialItems = _selectedCatalogIds
        .map<InitialOrderItemSpec>((id) => (catalogItemId: id, qty: 1))
        .toList();

    setState(() => _isSubmitting = true);
    try {
      final created = await widget.controller.createOrder(
        plateNumber: _plateController.text,
        vehicleModel: _modelController.text,
        customerName: _customerController.text,
        customerPhone: _phoneController.text,
        odometerKm: odometer,
        complaint: _complaintController.text,
        mechanicName: _mechanicController.text,
        initialItems: initialItems,
        initialDpIdr: dpAmount,
        dpMethod: _dpMethod,
      );
      if (mounted) {
        Navigator.of(context).pop(created);
      }
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Gagal menyimpan work order: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String? _requiredText(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.wsColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableItems = widget.controller.snapshot.catalog
        .where(
          (c) => c.isActive && (c.kind == CatalogKind.jasa || c.stockQty > 0),
        )
        .toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Tambah Servis Baru',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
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
              TextFormField(
                key: const Key('new_order_plate'),
                controller: _plateController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                style: context.tabularText(
                  theme.textTheme.bodyLarge,
                  monospace: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Plat Nomor',
                  hintText: 'Contoh: B 4821 KLM',
                ),
                validator: (v) => _requiredText(v, 'Plat nomor'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_model'),
                controller: _modelController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Model Motor',
                  hintText: 'Contoh: Honda Vario 160',
                ),
                validator: (v) => _requiredText(v, 'Model motor'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_customer'),
                controller: _customerController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Pelanggan',
                  hintText: 'Contoh: Pak Budi',
                ),
                validator: (v) => _requiredText(v, 'Nama pelanggan'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_phone'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                style: context.tabularText(theme.textTheme.bodyLarge),
                decoration: const InputDecoration(
                  labelText: 'No. HP / WhatsApp',
                  hintText: 'Contoh: 081234567890',
                ),
                validator: (v) => _requiredText(v, 'No. HP pelanggan'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_odometer'),
                controller: _odometerController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                style: context.tabularText(theme.textTheme.bodyLarge),
                decoration: const InputDecoration(
                  labelText: 'Odometer (km)',
                  hintText: 'Contoh: 18500',
                  suffixText: 'km',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Odometer wajib diisi.';
                  }
                  if (int.tryParse(v.trim()) == null) {
                    return 'Odometer harus berupa angka.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_mechanic'),
                controller: _mechanicController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Mekanik'),
                validator: (v) => _requiredText(v, 'Nama mekanik'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('new_order_complaint'),
                controller: _complaintController,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Keluhan Servis',
                  hintText: 'Contoh: Tarikan berat, ganti oli rutin',
                ),
                validator: (v) => _requiredText(v, 'Keluhan servis'),
              ),
              if (availableItems.isNotEmpty) ...[
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    'Item Jasa / Sparepart Awal (Opsional)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in availableItems) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      color: _selectedCatalogIds.contains(item.id)
                          ? colors.infoBg
                          : theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _selectedCatalogIds.contains(item.id)
                              ? colors.infoFg
                              : colors.controlBorder,
                          width: 1.2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CheckboxListTile(
                        value: _selectedCatalogIds.contains(item.id),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          item.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${item.kind.label} · ${formatIdr(item.priceIdr)}',
                          style: context.tabularText(
                            theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                        onChanged: _isSubmitting
                            ? null
                            : (selected) {
                                setState(() {
                                  if (selected == true) {
                                    _selectedCatalogIds.add(item.id);
                                  } else {
                                    _selectedCatalogIds.remove(item.id);
                                  }
                                });
                              },
                      ),
                    ),
                  ),
                ],
              ],
              if (_selectedCatalogIds.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('new_order_dp'),
                  controller: _dpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: context.tabularText(theme.textTheme.bodyLarge),
                  decoration: InputDecoration(
                    labelText: 'DP Awal (Opsional, Rp)',
                    prefixText: 'Rp ',
                    helperText: 'Kosongkan atau isi 0 jika belum ada uang muka',
                    helperStyle: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final m in PaymentMethod.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: _dpMethod == m,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: _isSubmitting
                            ? null
                            : (_) => setState(() => _dpMethod = m),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('new_order_submit'),
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.add_task_rounded),
                label: Text(_isSubmitting ? 'Menyimpan...' : 'Buat Work Order'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
