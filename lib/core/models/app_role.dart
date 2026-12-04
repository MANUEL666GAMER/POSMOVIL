enum AppRole {
  admin,
  cashier;

  static AppRole fromString(String role) {
    return AppRole.values.firstWhere(
      (e) => e.name == role,
      orElse: () => AppRole.cashier,
    );
  }
}