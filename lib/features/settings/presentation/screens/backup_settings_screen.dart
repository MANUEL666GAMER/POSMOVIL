import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../backup/services/drive_backup_service.dart';
import '../../data/settings_repository.dart';

class BackupSettingsScreen extends ConsumerStatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  ConsumerState<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends ConsumerState<BackupSettingsScreen> {
  String _lastBackup = 'Sin respaldo';
  String _frequency = 'semanal'; // 'diario', 'semanal', 'horas', 'manual'
  int _everyHours = 6;
  String _backupTime = '8:00 p. m.';
  bool _wifiOnly = true;
  bool _isWorking = false;

  final _times = ['6:00 p. m.', '8:00 p. m.', '9:00 p. m.', '10:00 p. m.', '11:00 p. m.'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(settingsRepositoryProvider);
    _lastBackup = await repo.getSetting('last_backup_at') ?? 'Sin respaldo';
    _frequency = await repo.getSetting('backup_frequency') ?? 'semanal';
    _everyHours = int.tryParse(await repo.getSetting('backup_hours') ?? '6') ?? 6;
    _backupTime = await repo.getSetting('backup_time') ?? '8:00 p. m.';
    _wifiOnly = (await repo.getSetting('backup_wifi_only') ?? 'true') == 'true';
    if (mounted) setState(() {});
  }

  Future<void> _persistPrefs() async {
    final repo = ref.read(settingsRepositoryProvider);
    await repo.saveSetting('backup_frequency', _frequency);
    await repo.saveSetting('backup_hours', '$_everyHours');
    await repo.saveSetting('backup_time', _backupTime);
    await repo.saveSetting('backup_wifi_only', '$_wifiOnly');
  }

  String get _summaryText {
    switch (_frequency) {
      case 'diario':
        return 'Se guardará cada día a las $_backupTime.';
      case 'semanal':
        return 'Se guardará cada semana a las $_backupTime.';
      case 'horas':
        return 'Se guardará cada $_everyHours ${_everyHours == 1 ? 'hora' : 'horas'}.';
      default:
        return 'Solo se guarda cuando tú lo pidas.';
    }
  }

  Future<void> _backupNow() async {
    setState(() => _isWorking = true);
    try {
      await ref.read(driveBackupServiceProvider).backupDatabase();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Respaldo guardado en Google Drive'), backgroundColor: context.pos.brand),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo respaldar: $e'), backgroundColor: context.pos.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _restoreNow() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Restaurar desde tu respaldo?'),
        content: Text(
          'Esto reemplazará la información actual con la copia del $_lastBackup. Lo que hiciste después se perderá.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, regresar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.pos.accent, foregroundColor: context.pos.onAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, restaurar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isWorking = true);
    try {
      await ref.read(driveBackupServiceProvider).restoreLatestBackup();
      if (!mounted) return;
      ref.read(authStateProvider.notifier).state = null;
      context.go('/login');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al restaurar: $e'), backgroundColor: context.pos.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return Scaffold(
      appBar: AppBar(toolbarHeight: 68, title: const Text('Respaldo en Google Drive')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 672),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Mensaje tranquilizador
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.infoSoft, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Icon(Icons.shield_rounded, color: c.info, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tus datos están guardados en tu teléfono y también puedes guardar una copia en tu Google Drive.',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.info),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. Estado y botones inmediatos
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: c.cardBorder ?? Border.all(color: c.line),
                  boxShadow: c.shadowCard,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: c.brand, size: 28),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Último respaldo', style: TextStyle(fontSize: 14, color: c.muted)),
                            Text(_lastBackup, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.ink)),
                          ],
                        ),
                      ],
                    ),
                    if (_isWorking) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 60,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.brand,
                          foregroundColor: c.onBrand,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _isWorking ? null : _backupNow,
                        icon: const Icon(Icons.cloud_upload_rounded),
                        label: const Text('Respaldar ahora', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 56,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: c.line),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _isWorking ? null : _restoreNow,
                        icon: const Icon(Icons.cloud_download_rounded),
                        label: const Text('Restaurar desde mi respaldo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. Frecuencia de respaldo (2x2)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: c.cardBorder ?? Border.all(color: c.line),
                  boxShadow: c.shadowCard,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('¿Cada cuánto guardar tu respaldo?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.ink)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _FreqOption(
                            label: 'Cada día',
                            selected: _frequency == 'diario',
                            onTap: () {
                              setState(() => _frequency = 'diario');
                              _persistPrefs();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FreqOption(
                            label: 'Cada semana',
                            selected: _frequency == 'semanal',
                            onTap: () {
                              setState(() => _frequency = 'semanal');
                              _persistPrefs();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _FreqOption(
                            label: _frequency == 'horas' ? 'Cada $_everyHours horas' : 'Cada ___ horas',
                            selected: _frequency == 'horas',
                            onTap: () {
                              setState(() => _frequency = 'horas');
                              _persistPrefs();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FreqOption(
                            label: 'Solo manual',
                            selected: _frequency == 'manual',
                            onTap: () {
                              setState(() => _frequency = 'manual');
                              _persistPrefs();
                            },
                          ),
                        ),
                      ],
                    ),

                    if (_frequency == 'horas') ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Cada cuántas horas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink)),
                          Row(
                            children: [
                              IconButton(
                                style: IconButton.styleFrom(backgroundColor: c.canvas, minimumSize: const Size(56, 56)),
                                icon: const Icon(Icons.remove_rounded),
                                onPressed: _everyHours > 1
                                    ? () {
                                        setState(() => _everyHours--);
                                        _persistPrefs();
                                      }
                                    : null,
                              ),
                              SizedBox(
                                width: 48,
                                child: Text('$_everyHours', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                              ),
                              IconButton(
                                style: IconButton.styleFrom(backgroundColor: c.brandSoft, foregroundColor: c.brandDark, minimumSize: const Size(56, 56)),
                                icon: const Icon(Icons.add_rounded),
                                onPressed: _everyHours < 24
                                    ? () {
                                        setState(() => _everyHours++);
                                        _persistPrefs();
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],

                    if (_frequency == 'diario' || _frequency == 'semanal') ...[
                      const SizedBox(height: 16),
                      Text('¿A qué hora?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.ink)),
                      Text('Mejor cuando ya cerraste la tienda.', style: TextStyle(fontSize: 14, color: c.muted)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _times.map((t) {
                          final selected = _backupTime == t;
                          return ChoiceChip(
                            label: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                            ),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _backupTime = t);
                              _persistPrefs();
                            },
                          );
                        }).toList(),
                      ),
                    ],

                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: c.brandSoft, borderRadius: BorderRadius.circular(14)),
                      child: Text(
                        _summaryText,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.brandDark),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. Solo con Wi-Fi
              Material(
                color: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: c.line),
                ),
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  title: Text('Solo con Wi-Fi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.ink)),
                  subtitle: Text('Para no gastar tus datos del celular', style: TextStyle(fontSize: 14, color: c.muted)),
                  value: _wifiOnly,
                  onChanged: (v) {
                    setState(() => _wifiOnly = v);
                    _persistPrefs();
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreqOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FreqOption({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? c.brandSoft : c.canvas,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? c.brand : c.line, width: selected ? 2.5 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected) ...[
              Icon(Icons.check_circle_rounded, color: c.brand, size: 22),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: selected ? c.brandDark : c.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}