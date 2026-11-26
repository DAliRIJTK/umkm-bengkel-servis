import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:umkm_app/domain/workshop_exceptions.dart';
import 'package:umkm_app/domain/workshop_logic.dart';
import 'package:umkm_app/domain/workshop_models.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/widgets/pin_dialog.dart';
import 'package:umkm_app/ui/widgets/workshop_badges.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final WorkshopController controller;

  Future<void> _handleEditProfile(BuildContext context) async {
    if (!controller.isAdminUnlocked) {
      final unlocked = await showAdminPinDialog(context, controller);
      if (!unlocked || !context.mounted) return;
    }
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => _EditWorkshopProfileDialog(
        controller: controller,
        settings: controller.snapshot.settings,
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil bengkel berhasil diperbarui.')),
      );
    }
  }

  Future<void> _handleChangePin(BuildContext context) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ChangeAdminPinDialog(controller: controller),
    );
    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN Admin berhasil diperbarui.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.snapshot.settings;
        final colors = context.wsColors;
        final textTheme = Theme.of(context).textTheme;
        final isUnlocked = controller.isAdminUnlocked;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tema Tampilan',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text('Terang'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text('Gelap'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                        ),
                      ],
                      selected: {controller.themeMode},
                      onSelectionChanged: (selection) {
                        controller.setThemeMode(selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.storefront_outlined,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Profil Bengkel',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          key: const Key('settings_edit_profile_btn'),
                          onPressed: () => _handleEditProfile(context),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Ubah Profil'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _InfoRow(
                      label: 'Nama Bengkel',
                      value: settings.workshopName,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'No. Telepon / WA',
                      value: settings.workshopPhone,
                      isTabular: true,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Interval Servis Berikutnya (km)',
                      value: '${formatNumber(settings.defaultNextServiceKm)} km',
                      isTabular: true,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Interval Servis Berikutnya (hari)',
                      value:
                          '${formatNumber(settings.defaultNextServiceDays)} hari',
                      isTabular: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.security_outlined,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Keamanan & PIN Admin',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        StatusPill(
                          label: isUnlocked ? 'TERBUKA' : 'TERKUNCI',
                          background:
                              isUnlocked ? colors.successBg : colors.neutralBg,
                          foreground:
                              isUnlocked ? colors.successFg : colors.neutralFg,
                          icon: isUnlocked
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (isUnlocked)
                          OutlinedButton.icon(
                            onPressed: controller.lockAdmin,
                            icon: const Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Kunci Admin'),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () =>
                                showAdminPinDialog(context, controller),
                            icon: const Icon(
                              Icons.lock_open_rounded,
                              size: 18,
                            ),
                            label: const Text('Buka Admin'),
                          ),
                        OutlinedButton.icon(
                          key: const Key('settings_change_pin_btn'),
                          onPressed: () => _handleChangePin(context),
                          icon: const Icon(Icons.pin_outlined, size: 18),
                          label: const Text('Ganti PIN Admin'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'PIN demo awal lokal: 123456 — ubah sebelum dipakai operasional bengkel.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isTabular = false,
  });

  final String label;
  final String value;
  final bool isTabular;

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: isTabular ? context.tabularText(valueStyle) : valueStyle,
          ),
        ),
      ],
    );
  }
}

class _EditWorkshopProfileDialog extends StatefulWidget {
  const _EditWorkshopProfileDialog({
    required this.controller,
    required this.settings,
  });

  final WorkshopController controller;
  final WorkshopSettings settings;

  @override
  State<_EditWorkshopProfileDialog> createState() =>
      _EditWorkshopProfileDialogState();
}

class _EditWorkshopProfileDialogState
    extends State<_EditWorkshopProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _kmCtrl;
  late final TextEditingController _daysCtrl;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.settings.workshopName);
    _phoneCtrl = TextEditingController(text: widget.settings.workshopPhone);
    _kmCtrl = TextEditingController(
      text: '${widget.settings.defaultNextServiceKm}',
    );
    _daysCtrl = TextEditingController(
      text: '${widget.settings.defaultNextServiceDays}',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _kmCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final km = int.tryParse(_kmCtrl.text.trim());
    final days = int.tryParse(_daysCtrl.text.trim());
    if (km == null || days == null) {
      setState(() => _errorText = 'Interval km dan hari harus berupa angka.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await widget.controller.updateWorkshopSettings(
        workshopName: _nameCtrl.text,
        workshopPhone: _phoneCtrl.text,
        defaultNextServiceKm: km,
        defaultNextServiceDays: days,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() {
          _errorText = e.message;
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;

    return AlertDialog(
      title: const Text('Ubah Profil Bengkel'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Bengkel',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Nama bengkel wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'No. Telepon / WhatsApp',
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.length < 9 || digits.length > 15) {
                      return 'Masukkan 9–15 digit nomor HP.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _kmCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Interval Servis Berikutnya (km)',
                    suffixText: 'km',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Interval km harus > 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _daysCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Interval Servis Berikutnya (hari)',
                    suffixText: 'hari',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Interval hari harus > 0.';
                    }
                    return null;
                  },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.dangerBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorText!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.dangerFg,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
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

class _ChangeAdminPinDialog extends StatefulWidget {
  const _ChangeAdminPinDialog({required this.controller});

  final WorkshopController controller;

  @override
  State<_ChangeAdminPinDialog> createState() => _ChangeAdminPinDialogState();
}

class _ChangeAdminPinDialogState extends State<_ChangeAdminPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPinCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _currentPinCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.controller.changeAdminPin(
        currentPin: _currentPinCtrl.text.trim(),
        newPin: _newPinCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on WorkshopException catch (e) {
      if (mounted) {
        setState(() {
          _errorText = e.message;
          _submitting = false;
        });
      }
    }
  }

  String? _validatePin(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(v)) {
      return 'PIN harus 4–8 digit angka.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wsColors;

    return AlertDialog(
      title: const Text('Ganti PIN Admin'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _currentPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'PIN Saat Ini',
                  ),
                  validator: _validatePin,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _newPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'PIN Baru (4–8 digit)',
                  ),
                  validator: _validatePin,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _confirmPinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi PIN Baru',
                  ),
                  validator: (v) {
                    final base = _validatePin(v);
                    if (base != null) return base;
                    if ((v ?? '').trim() != _newPinCtrl.text.trim()) {
                      return 'Konfirmasi PIN baru tidak cocok.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _submitting ? null : _submit(),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.dangerBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorText!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.dangerFg,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Menyimpan...' : 'Simpan PIN'),
        ),
      ],
    );
  }
}
