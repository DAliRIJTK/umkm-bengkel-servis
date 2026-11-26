import 'package:flutter/material.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

/// Prompts for the Owner Admin PIN (4-8 digits) and returns true when unlocked.
Future<bool> showAdminPinDialog(
  BuildContext context,
  WorkshopController controller,
) async {
  if (controller.isAdminUnlocked) return true;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _AdminPinDialog(controller: controller),
  );
  return result == true;
}

class _AdminPinDialog extends StatefulWidget {
  const _AdminPinDialog({required this.controller});

  final WorkshopController controller;

  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.controller.unlockAdmin(_pinController.text.trim());
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() => _errorText = e.message);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _errorText = 'Gagal memverifikasi PIN: $e');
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
    return AlertDialog(
      title: const Text('Verifikasi PIN Pemilik'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masukkan PIN 4–8 digit untuk membuka restock sparepart, edit katalog, dan rekap kas.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('admin_pin_input'),
                  controller: _pinController,
                  obscureText: _obscure,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'PIN Admin',
                    hintText: 'Masukkan 4–8 digit PIN',
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Tampilkan PIN' : 'Sembunyikan PIN',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (val) {
                    final v = (val ?? '').trim();
                    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(v)) {
                      return 'Masukkan 4–8 digit angka.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _submitting ? null : _submit(),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  InlineErrorBanner(message: _errorText!),
                ],
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.controller.isPinRateLimited
                        ? 'Terkunci sementara (${widget.controller.pinLockRemainingSeconds} dtk)'
                        : 'Sisa percobaan: ${widget.controller.pinAttemptsRemaining} dari 5',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: widget.controller.isPinRateLimited
                          ? Theme.of(context).colorScheme.error
                          : colors.mutedForeground,
                    ),
                  ),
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
          key: const Key('admin_pin_submit'),
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Memeriksa...' : 'Buka Admin'),
        ),
      ],
    );
  }
}
