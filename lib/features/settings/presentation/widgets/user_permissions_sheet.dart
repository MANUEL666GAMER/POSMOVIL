import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../../auth/data/auth_repository.dart';

class UserPermissionsSheet extends ConsumerStatefulWidget {
  final User user;
  final VoidCallback onSaved;

  const UserPermissionsSheet({
    super.key,
    required this.user,
    required this.onSaved,
  });

  @override
  ConsumerState<UserPermissionsSheet> createState() => _UserPermissionsSheetState();
}

class _UserPermissionsSheetState extends ConsumerState<UserPermissionsSheet> {
  late Set<AppPermission> _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = PermissionService.effectivePermissions(widget.user);
  }

  Future<void> _save({bool resetToRole = false}) async {
    setState(() => _saving = true);
    await ref.read(authRepositoryProvider).updateUserPermissions(
          widget.user.id,
          resetToRole ? null : _selected,
        );
    widget.onSaved();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    final role = AppRole.fromString(widget.user.role);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Permisos de ${widget.user.name}',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.ink),
                      ),
                      Text(
                        role == AppRole.admin ? 'Rol base: Administrador' : 'Rol base: Cajero',
                        style: TextStyle(fontSize: 14, color: c.muted),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _saving ? null : () => _save(resetToRole: true),
                  child: const Text('Restablecer'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: AppPermission.values.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: c.line),
                itemBuilder: (context, index) {
                  final perm = AppPermission.values[index];
                  final enabled = _selected.contains(perm);
                  return SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text(
                      perm.label,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink),
                    ),
                    subtitle: Text(
                      perm.description,
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                    value: enabled,
                    onChanged: (val) {
                      setState(() {
                        if (val) {
                          _selected.add(perm);
                        } else {
                          _selected.remove(perm);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : () => _save(),
                child: const Text(
                  'Guardar permisos',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}