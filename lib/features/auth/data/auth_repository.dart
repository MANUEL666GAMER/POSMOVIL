import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/crypto_utils.dart';
import '../../../core/models/app_role.dart';
import '../../../core/permissions/permission_service.dart'; // Make sure AppRole is imported

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.read(databaseProvider));
});

class AuthRepository {
  final AppDatabase _db;
  AuthRepository(this._db);

  Future<List<User>> getActiveUsers() async {
    return await (_db.select(_db.users)..where((u) => u.isActive.equals(true))).get();
  }

  Future<User> createUser({required String name, required String pin, required AppRole role}) async {
    const uuid = Uuid();
    final id = uuid.v4();
    final salt = uuid.v4(); 
    final pinHash = CryptoUtils.hashPin(pin, salt);
    final now = DateTime.now();

    final companion = UsersCompanion.insert(
      id: id,
      name: name,
      pinHash: pinHash,
      pinSalt: salt,
      role: role.name,
      createdAt: now,
      updatedAt: now,
    );

    await _db.into(_db.users).insert(companion);
    return (await (_db.select(_db.users)..where((u) => u.id.equals(id))).getSingle());
  }

  Future<User?> verifyPin(User user, String enteredPin) async {
    final expectedHash = user.pinHash;
    final generatedHash = CryptoUtils.hashPin(enteredPin, user.pinSalt);
    
    if (expectedHash == generatedHash) {
      return user;
    }
    return null;
  }

  /// Verifica si un PIN de 4 dígitos ya está en uso por otro usuario activo
  Future<bool> isPinInUse(String pin, {String? exceptUserId}) async {
    final users = await getActiveUsers();
    for (final u in users) {
      if (exceptUserId != null && u.id == exceptUserId) continue;
      // FIX: Changed PinHasher to CryptoUtils
      final candidateHash = CryptoUtils.hashPin(pin, u.pinSalt);
      if (candidateHash == u.pinHash) return true;
    }
    return false;
  }

  /// Actualiza nombre, rol y opcionalmente el PIN de un usuario
  Future<void> updateUser({
    required String id,
    required String name,
    required AppRole role,
    String? newPin,
  }) async {
    String? newHash;
    String? newSalt;
    
    if (newPin != null && newPin.isNotEmpty) {
      // FIX: Standardized salt generation to Uuid and hashing to CryptoUtils
      newSalt = const Uuid().v4();
      newHash = CryptoUtils.hashPin(newPin, newSalt);
    }

    await (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        name: Value(name.trim()),
        role: Value(role.name), // FIX: Standardized to role.name to match createUser
        pinHash: newHash != null ? Value(newHash) : const Value.absent(),
        pinSalt: newSalt != null ? Value(newSalt) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Baja lógica del usuario (conserva historial de ventas, cortes y auditoría)
  Future<void> deactivateUser(String id) async {
    final now = DateTime.now();
    await (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        isActive: const Value(false),
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateUserPermissions(String userId, Set<AppPermission>? permissions) async {
    final serialized = permissions == null ? null : PermissionService.serialize(permissions);
    await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(customPermissions: Value(serialized)),
    );
  }


}