import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/permissions/permission_service.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../widgets/user_permissions_sheet.dart';

class UsersManagementScreen extends ConsumerWidget {
  const UsersManagementScreen({super.key});

  static const _avatarPalette = [
    Color(0xFF2E7D32),
    Color(0xFFF57C00),
    Color(0xFF8E6CB5),
    Color(0xFF1E88E5),
    Color(0xFFC62828),
    Color(0xFF6D4C41),
  ];

  void _openPermissionsSheet(BuildContext context, WidgetRef ref, User user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => UserPermissionsSheet(
        user: user,
        onSaved: () {
          ref.invalidate(usersListProvider);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Permisos de ${user.name} guardados'),
                backgroundColor: context.pos.brand,
              ),
            );
          }
        },
      ),
    );
  }

  void _openUserSheet(
    BuildContext context,
    WidgetRef ref, {
    User? existing,
    required int adminCount,
    required String currentUserId,
  }) {
    final isTablet = MediaQuery.of(context).size.width >= 768;
    final sheet = _UserFormSheet(
      existing: existing,
      adminCount: adminCount,
      currentUserId: currentUserId,
      onEditPermissions: existing == null
          ? null
          : () => _openPermissionsSheet(context, ref, existing),
    );

    if (isTablet) {
      showDialog(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: sheet),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (_) => sheet,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.pos;
    final usersAsync = ref.watch(usersListProvider);
    final currentUser = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(toolbarHeight: 68, title: const Text('Usuarios y roles')),
      body: usersAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: e.toString()),
        data: (users) {
          final adminCount = users.where((u) => AppRole.fromString(u.role) == AppRole.admin).length;

          final usersCard = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: c.cardBorder ?? Border.all(color: c.line),
                  boxShadow: c.shadowCard,
                ),
                child: Column(
                  children: List.generate(users.length, (i) {
                    final u = users[i];
                    final isAdmin = AppRole.fromString(u.role) == AppRole.admin;
                    final isMe = u.id == currentUser?.id;
                    final hasCustomPerms = u.customPermissions != null;
                    final avatarColor = _avatarPalette[i % _avatarPalette.length];

                    return Column(
                      children: [
                        if (i > 0) Divider(height: 1, color: c.line),
                        InkWell(
                          onTap: () => _openUserSheet(
                            context,
                            ref,
                            existing: u,
                            adminCount: adminCount,
                            currentUserId: currentUser?.id ?? '',
                          ),
                          borderRadius: BorderRadius.circular(18),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: avatarColor,
                                  child: Text(
                                    u.name[0].toUpperCase(),
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isMe ? '${u.name} (tú)' : u.name,
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.ink),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        hasCustomPerms ? 'PIN •••• · Permisos personalizados' : 'PIN ••••',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: hasCustomPerms ? c.brandDark : c.muted,
                                          fontWeight: hasCustomPerms ? FontWeight.w700 : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isAdmin ? c.brandSoft : c.accentSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isAdmin ? 'Administrador' : 'Cajero',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: isAdmin ? c.brandDark : c.accentDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.chevron_right_rounded, color: c.faint),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 60,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.brand,
                    foregroundColor: c.onBrand,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _openUserSheet(
                    context,
                    ref,
                    adminCount: adminCount,
                    currentUserId: currentUser?.id ?? '',
                  ),
                  icon: const Icon(Icons.person_add_rounded, size: 24),
                  label: const Text('Agregar usuario', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          );

          const permissionsTable = _PermissionsTableCard();

          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 1024) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: usersCard),
                      const SizedBox(width: 24),
                      Expanded(child: permissionsTable),
                    ],
                  ),
                );
              }
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 672),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      usersCard,
                      const SizedBox(height: 24),
                      permissionsTable,
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _UserFormSheet extends ConsumerStatefulWidget {
  final User? existing;
  final int adminCount;
  final String currentUserId;
  final VoidCallback? onEditPermissions;

  const _UserFormSheet({
    this.existing,
    required this.adminCount,
    required this.currentUserId,
    this.onEditPermissions,
  });

  @override
  ConsumerState<_UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends ConsumerState<_UserFormSheet> {
  late final TextEditingController _nameCtrl;
  final _pinCtrl = TextEditingController();
  late AppRole _role;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;
  bool get _isLastAdmin =>
      _isEditing &&
      AppRole.fromString(widget.existing!.role) == AppRole.admin &&
      widget.adminCount <= 1;
  bool get _isSelf => _isEditing && widget.existing!.id == widget.currentUserId;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _role = _isEditing ? AppRole.fromString(widget.existing!.role) : AppRole.cashier;
    _nameCtrl.addListener(() => setState(() {}));
    _pinCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  bool get _canSave {
    if (_nameCtrl.text.trim().isEmpty) return false;
    final pin = _pinCtrl.text.trim();
    if (!_isEditing) return RegExp(r'^\d{4}$').hasMatch(pin);
    return pin.isEmpty || RegExp(r'^\d{4}$').hasMatch(pin);
  }

  Future<void> _save() async {
    final pin = _pinCtrl.text.trim();
    final repo = ref.read(authRepositoryProvider);

    setState(() => _isSaving = true);
    try {
      final name = _nameCtrl.text.trim();
      if (_isEditing) {
        await repo.updateUser(
          id: widget.existing!.id,
          name: name,
          role: _role,
          newPin: pin.isEmpty ? null : pin,
        );
      } else {
        await repo.createUser(name: name, pin: pin, role: _role);
      }

      ref.invalidate(usersListProvider);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Usuario actualizado' : '$name ya puede entrar'),
            backgroundColor: context.pos.brand,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeUser() async {
    final u = widget.existing!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Quitar a ${u.name}?'),
        content: const Text('Ya no podrá entrar a la caja. Sus ventas pasadas se conservan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, regresar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.pos.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, quitar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await ref.read(authRepositoryProvider).deactivateUser(u.id);
    ref.invalidate(usersListProvider);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'Editar a ${widget.existing!.name}' : 'Agregar usuario',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c.ink),
                  ),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, size: 28)),
              ],
            ),
            const SizedBox(height: 14),
            Text('Nombre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink)),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                hintText: 'Ej. Carmen',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Rol', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _RoleChoiceButton(
                    label: 'Cajero',
                    selected: _role == AppRole.cashier,
                    enabled: !_isLastAdmin,
                    onTap: () => setState(() => _role = AppRole.cashier),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _RoleChoiceButton(
                    label: 'Administrador',
                    selected: _role == AppRole.admin,
                    enabled: true,
                    onTap: () => setState(() => _role = AppRole.admin),
                  ),
                ),
              ],
            ),
            if (_isLastAdmin) ...[
              const SizedBox(height: 6),
              Text('Debe haber al menos un administrador.', style: TextStyle(fontSize: 14, color: c.muted)),
            ],
            const SizedBox(height: 16),
            Text(
              _isEditing ? 'Nuevo PIN de 4 números (opcional)' : 'PIN de 4 números',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 8),
              decoration: InputDecoration(
                hintText: _isEditing ? '••••' : '0000',
                counterText: '',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 60,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.brand,
                  foregroundColor: c.onBrand,
                  disabledBackgroundColor: c.brandDisabled,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _canSave && !_isSaving ? _save : null,
                child: const Text('Guardar', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              ),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onEditPermissions?.call();
                },
                icon: const Icon(Icons.lock_person_rounded),
                label: const Text('Personalizar permisos', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  context.push('/auditoria?usuario=${widget.existing!.id}');
                },
                icon: const Icon(Icons.history_rounded),
                label: const Text('Ver su actividad', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              if (!_isLastAdmin && !_isSelf) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    foregroundColor: c.danger,
                  ),
                  onPressed: _removeUser,
                  icon: const Icon(Icons.person_remove_rounded),
                  label: const Text('Quitar usuario', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _RoleChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _RoleChoiceButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.brandSoft : c.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? c.brand : c.line, width: selected ? 2.5 : 1),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: selected ? c.brandDark : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionsTableCard extends StatelessWidget {
  const _PermissionsTableCard();

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    final rows = [
      ('Vender (varias ventas abiertas)', 'Sí', 'Sí'),
      ('Consultar productos', 'Sí', 'Sí'),
      ('Agregar/editar productos y precios', 'Sí', 'No'),
      ('Ver costos y ganancias', 'Sí', 'No'),
      ('Inventario (entradas y ajustes)', 'Sí', 'Solo consultar'),
      ('Corte de caja propio', 'Sí', 'Sí'),
      ('Ver cortes de otros usuarios', 'Sí', 'No'),
      ('Reportes y auditoría', 'Sí', 'No'),
      ('Usuarios y configuración', 'Sí', 'No'),
      ('Cambiar modo claro/oscuro', 'Sí', 'Sí'),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(20),
        border: c.cardBorder ?? Border.all(color: c.line),
        boxShadow: c.shadowCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Qué puede hacer cada quien?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: c.ink)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(flex: 3, child: SizedBox()),
              Expanded(child: Text('Admin', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: c.brandDark))),
              Expanded(child: Text('Cajero', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: c.accentDark))),
            ],
          ),
          Divider(height: 16, color: c.line),
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: Text(r.$1, style: TextStyle(fontSize: 15, color: c.ink))),
                    Expanded(child: _PermCell(value: r.$2)),
                    Expanded(child: _PermCell(value: r.$3)),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _PermCell extends StatelessWidget {
  final String value;
  const _PermCell({required this.value});

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    if (value == 'Sí') return Icon(Icons.check_rounded, color: c.brand, size: 22);
    if (value == 'No') return Icon(Icons.close_rounded, color: c.faint, size: 20);
    return Text(
      value,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.accentDark),
    );
  }
}