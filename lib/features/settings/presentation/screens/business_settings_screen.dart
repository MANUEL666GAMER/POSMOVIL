import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../data/settings_repository.dart';

class BusinessSettingsScreen extends ConsumerStatefulWidget {
  const BusinessSettingsScreen({super.key});

  @override
  ConsumerState<BusinessSettingsScreen> createState() => _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState extends ConsumerState<BusinessSettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _ticketCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
    _nameCtrl.addListener(() => setState(() {}));
  }

  Future<void> _load() async {
    final repo = ref.read(settingsRepositoryProvider);
    _nameCtrl.text = await repo.getSetting('business_name') ?? '';
    _ownerCtrl.text = await repo.getSetting('business_owner') ?? '';
    _phoneCtrl.text = await repo.getSetting('business_phone') ?? '';
    _addressCtrl.text = await repo.getSetting('business_address') ?? '';
    _ticketCtrl.text =
        await repo.getSetting('ticket_message') ?? '¡Gracias por su compra! Vuelva pronto.';
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _ticketCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      await repo.saveSetting('business_name', name);
      await repo.saveSetting('business_owner', _ownerCtrl.text.trim());
      await repo.saveSetting('business_phone', _phoneCtrl.text.trim());
      await repo.saveSetting('business_address', _addressCtrl.text.trim());
      await repo.saveSetting('ticket_message', _ticketCtrl.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Datos guardados'), backgroundColor: context.pos.brand),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    final canSave = _nameCtrl.text.trim().isNotEmpty && !_isSaving;

    return Scaffold(
      appBar: AppBar(toolbarHeight: 68, title: const Text('Datos del negocio')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _FieldCard(
                label: 'Nombre del negocio',
                controller: _nameCtrl,
                hint: 'Frutería Doña Lupe',
              ),
              const SizedBox(height: 12),
              _FieldCard(
                label: 'Nombre del dueño (para transferencias)',
                controller: _ownerCtrl,
                hint: 'Guadalupe Hernández',
              ),
              const SizedBox(height: 12),
              _FieldCard(
                label: 'Teléfono (opcional)',
                controller: _phoneCtrl,
                hint: '55 1234 5678',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              _FieldCard(
                label: 'Dirección (aparece en el ticket)',
                controller: _addressCtrl,
                hint: 'Mercado Hidalgo, local 14, Col. Centro',
              ),
              const SizedBox(height: 12),
              _FieldCard(
                label: 'Mensaje al final del ticket',
                controller: _ticketCtrl,
                hint: '¡Gracias por su compra! Vuelva pronto.',
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 64,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.brand,
                    foregroundColor: c.onBrand,
                    disabledBackgroundColor: c.brandDisabled,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: canSave ? _save : null,
                  child: const Text('Guardar', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  const _FieldCard({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: c.cardBorder ?? Border.all(color: c.line),
        boxShadow: c.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: hint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}