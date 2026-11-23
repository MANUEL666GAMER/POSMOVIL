import '../models/app_role.dart';
export '../models/app_role.dart';

enum AppPermission {
  sell,
  viewProducts,
  manageProducts,
  viewCosts,
  manageInventory,
  ownCashClose,
  shareOwnCashClose,
  viewAllCashCloses,
  viewReports,
  exportReports,
  manageSettings,
  changeTheme,
}

class PermissionService {
  static bool can(AppRole role, AppPermission permission) {
    if (role == AppRole.admin) {
      return true;
    }

    switch (permission) {
      case AppPermission.sell:
      case AppPermission.viewProducts:
      case AppPermission.ownCashClose:
      case AppPermission.shareOwnCashClose:
      case AppPermission.changeTheme:
        return true;
      case AppPermission.manageProducts:
      case AppPermission.viewCosts:
      case AppPermission.manageInventory:
      case AppPermission.viewAllCashCloses:
      case AppPermission.viewReports:
      case AppPermission.exportReports:
      case AppPermission.manageSettings:
        return false;
    }
  }
}