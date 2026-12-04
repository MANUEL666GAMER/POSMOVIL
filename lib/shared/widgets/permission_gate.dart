import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/permissions/permission_service.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

class PermissionGate extends ConsumerWidget {
  final AppRole? currentRole; // Opcional para no romper pantallas existentes
  final AppPermission requiredPermission;
  final Widget child;
  final Widget fallback;

  const PermissionGate({
    super.key,
    this.currentRole,
    required this.requiredPermission,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider);
    final allowed = user != null
        ? PermissionService.canUser(user, requiredPermission)
        : (currentRole != null && PermissionService.can(currentRole!, requiredPermission));

    return allowed ? child : fallback;
  }
}