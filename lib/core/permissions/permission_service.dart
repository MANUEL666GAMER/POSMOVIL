import '../database/app_database.dart';
import '../models/app_role.dart';
export '../models/app_role.dart';

enum AppPermission {
  sell('Cobrar y hacer ventas', 'Usar la caja registradora'),
  viewProducts('Ver catálogo', 'Consultar productos y precios'),
  manageProducts('Editar productos', 'Crear, modificar o borrar productos'),
  viewCosts('Ver costos y ganancias', 'Ver precios de compra y valuación'),
  manageInventory('Mover inventario', 'Registrar entradas, ajustes y mermas'),
  ownCashClose('Hacer su corte de caja', 'Abrir turno y cerrar su propia caja'),
  shareOwnCashClose('Compartir su corte', 'Enviar resumen de corte por WhatsApp'),
  viewAllCashCloses('Ver todos los cortes', 'Consultar cortes de otros usuarios'),
  viewReports('Ver reportes', 'Acceder a estadísticas y ventas del día'),
  exportReports('Exportar reportes', 'Descargar archivos CSV / Excel'),
  manageSettings('Configuración y usuarios', 'Administrar permisos, negocio y respaldos'),
  changeTheme('Cambiar tema', 'Alternar entre modo claro y oscuro');

  final String label;
  final String description;
  const AppPermission(this.label, this.description);
}

class PermissionService {
  /// Permisos base según el rol
  static Set<AppPermission> defaultsForRole(AppRole role) {
    if (role == AppRole.admin) {
      return AppPermission.values.toSet();
    }
    return {
      AppPermission.sell,
      AppPermission.viewProducts,
      AppPermission.ownCashClose,
      AppPermission.shareOwnCashClose,
      AppPermission.changeTheme,
    };
  }

  /// Convierte el texto guardado en BD a un Set de permisos
  static Set<AppPermission> effectivePermissions(User user) {
    final role = AppRole.fromString(user.role);
    if (user.customPermissions == null) {
      return defaultsForRole(role);
    }
    if (user.customPermissions!.trim().isEmpty) {
      return {};
    }
    final names = user.customPermissions!.split(',');
    return AppPermission.values.where((p) => names.contains(p.name)).toSet();
  }

  /// Convierte un Set de permisos a texto para guardar en BD
  static String serialize(Set<AppPermission> permissions) {
    return permissions.map((p) => p.name).join(',');
  }

  /// Validación rápida por rol (mantiene compatibilidad con tu código actual)
  static bool can(AppRole role, AppPermission permission) {
    return defaultsForRole(role).contains(permission);
  }

  /// Validación real por usuario (toma en cuenta permisos personalizados)
  static bool canUser(User? user, AppPermission permission) {
    if (user == null) return false;
    return effectivePermissions(user).contains(permission);
  }
}