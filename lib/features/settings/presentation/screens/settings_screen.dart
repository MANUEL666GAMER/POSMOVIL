import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../data/settings_repository.dart';
import 'backup_settings_screen.dart';
import 'business_settings_screen.dart';
import 'users_management_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pos;
    final usersCount = ref.watch(usersListProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: const Text('Configuración'),
      ),
      body: FutureBuilder<Map<String, String>>(
        future: Future(() async {
          final repo = ref.read(settingsRepositoryProvider);
          return {
            'business': await repo.getSetting('business_name') ?? 'Frutería Doña Lupe',
            'backup': await repo.getSetting('last_backup_at') ?? 'Sin respaldo',
          };
        }),
        builder: (context, snap) {
          final businessName = snap.data?['business'] ?? 'Frutería Doña Lupe';
          final lastBackup = snap.data?['backup'] ?? 'Sin respaldo';

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 672),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(20),
                      border: c.cardBorder ?? Border.all(color: c.line),
                      boxShadow: c.shadowCard,
                    ),
                    child: Column(
                      children: [
                        _SettingsMenuTile(
                          icon: Icons.people_alt_rounded,
                          title: 'Usuarios y roles',
                          subtitle: '$usersCount ${usersCount == 1 ? 'persona puede' : 'personas pueden'} usar la caja',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const UsersManagementScreen()),
                          ),
                        ),
                        Divider(height: 1, color: c.line),
                        _SettingsMenuTile(
                          icon: Icons.cloud_upload_rounded,
                          title: 'Respaldo en Google Drive',
                          subtitle: 'Último respaldo: $lastBackup',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const BackupSettingsScreen()),
                          ),
                        ),
                        Divider(height: 1, color: c.line),
                        _SettingsMenuTile(
                          icon: Icons.storefront_rounded,
                          title: 'Datos del negocio',
                          subtitle: businessName,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const BusinessSettingsScreen()),
                          ),
                        ),
                        Divider(height: 1, color: c.line),
                        _SettingsMenuTile(
                          icon: Icons.history_rounded,
                          title: 'Auditoría',
                          subtitle: 'Cada movimiento de cada usuario',
                          onTap: () => context.push('/auditoria'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Center(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(minimumSize: const Size(0, 52)),
                      onPressed: () => context.go('/onboarding'),
                      icon: Icon(Icons.auto_awesome_rounded, color: c.brand),
                      label: Text(
                        'Ver asistente de primera vez',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.brandDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SettingsMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: c.brandSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: c.brand, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.ink)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, color: c.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.faint, size: 28),
          ],
        ),
      ),
    );
  }
}