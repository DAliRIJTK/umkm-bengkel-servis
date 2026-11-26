import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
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
      );
      if (mounted) {
        Navigator.of(context).pop(created);
      }
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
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
                    child: Text(
                      'Tambah Servis Baru',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.dangerBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: colors.dangerFg,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.dangerFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                key: const Key('new_order_plate'),
                controller: _plateController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                style: context.tabularText(theme.textTheme.bodyLarge),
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
                decoration: const InputDecoration(
                  labelText: 'Mekanik',
                ),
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
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('new_order_submit'),
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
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
