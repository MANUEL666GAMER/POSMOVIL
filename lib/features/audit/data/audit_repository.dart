import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/utils/money.dart';

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  return AuditRepository(ref.read(databaseProvider));
});

enum AuditEventType {
  all,
  sale,
  inventory,
  cashClose,
}

class AuditLogEntry {
  final String id;
  final DateTime timestamp;
  final String userId;
  final String userName;
  final AuditEventType type;
  final String title;
  final String subtitle;
  final String? amountLabel;
  final bool isWarning;

  AuditLogEntry({
    required this.id,
    required this.timestamp,
    required this.userId,
    required this.userName,
    required this.type,
    required this.title,
    required this.subtitle,
    this.amountLabel,
    this.isWarning = false,
  });
}

class AuditRepository {
  final AppDatabase _db;
  AuditRepository(this._db);

  Future<List<AuditLogEntry>> getAuditLogs({
    String? filterUserId,
    AuditEventType filterType = AuditEventType.all,
    int limit = 150,
  }) async {
    final usersList = await _db.select(_db.users).get();
    final userNames = {for (final u in usersList) u.id: u.name};
    final entries = <AuditLogEntry>[];

    // 1. Ventas (pagadas y canceladas)
    if (filterType == AuditEventType.all || filterType == AuditEventType.sale) {
      final salesQuery = _db.select(_db.sales)
        ..where((s) => s.status.isIn(['paid', 'cancelled']))
        ..orderBy([(s) => OrderingTerm.desc(s.updatedAt)])
        ..limit(limit);
      if (filterUserId != null && filterUserId.isNotEmpty) {
        salesQuery.where((s) => s.userId.equals(filterUserId));
      }

      final sales = await salesQuery.get();
      for (final s in sales) {
        final isCancelled = s.status == 'cancelled';
        final methodLabel = switch (s.paymentMethod) {
          'card' => 'Tarjeta',
          'transfer' => 'Transferencia',
          _ => 'Efectivo',
        };

        entries.add(
          AuditLogEntry(
            id: 'sale_${s.id}',
            timestamp: s.paidAt ?? s.updatedAt,
            userId: s.userId,
            userName: userNames[s.userId] ?? 'Usuario',
            type: AuditEventType.sale,
            title: isCancelled ? 'Venta cancelada' : 'Venta cobrada ($methodLabel)',
            subtitle: s.label != null && s.label!.isNotEmpty ? s.label! : 'Ticket #${s.id.substring(0, 6)}',
            amountLabel: MoneyUtils.formatCents(s.totalCents),
            isWarning: isCancelled,
          ),
        );
      }
    }

    // 2. Movimientos de inventario (compras, ajustes, mermas)
    if (filterType == AuditEventType.all || filterType == AuditEventType.inventory) {
      final invQuery = _db.select(_db.stockMovements).join([
        innerJoin(_db.products, _db.products.id.equalsExp(_db.stockMovements.productId)),
      ])
        ..where(_db.stockMovements.type.isNotValue('sale'))
        ..orderBy([OrderingTerm.desc(_db.stockMovements.createdAt)])
        ..limit(limit);

      if (filterUserId != null && filterUserId.isNotEmpty) {
        invQuery.where(_db.stockMovements.userId.equals(filterUserId));
      }

      final rows = await invQuery.get();
      for (final row in rows) {
        final mov = row.readTable(_db.stockMovements);
        final prod = row.readTable(_db.products);

        final typeLabel = switch (mov.type) {
          'purchase' => 'Entrada de mercancía',
          'waste' => 'Merma / pérdida',
          _ => 'Ajuste de inventario',
        };

        final qtyFormatted = prod.saleType == 'weight'
            ? '${(mov.quantity / 1000).toStringAsFixed(2)} kg'
            : '${mov.quantity} pzas';

        entries.add(
          AuditLogEntry(
            id: 'inv_${mov.id}',
            timestamp: mov.createdAt,
            userId: mov.userId,
            userName: userNames[mov.userId] ?? 'Usuario',
            type: AuditEventType.inventory,
            title: '$typeLabel · ${prod.name}',
            subtitle: (mov.reason != null && mov.reason!.isNotEmpty) ? mov.reason! : 'Sin observación',
            amountLabel: mov.quantity >= 0 ? '+$qtyFormatted' : qtyFormatted,
            isWarning: mov.type == 'waste' || mov.quantity < 0,
          ),
        );
      }
    }

    // 3. Cortes de caja y cambios de fondo inicial
    if (filterType == AuditEventType.all || filterType == AuditEventType.cashClose) {
      final closesQuery = _db.select(_db.cashCloses)
        ..orderBy([(c) => OrderingTerm.desc(c.openedAt)])
        ..limit(limit);
      if (filterUserId != null && filterUserId.isNotEmpty) {
        closesQuery.where((c) => c.userId.equals(filterUserId));
      }

      final closes = await closesQuery.get();
      for (final c in closes) {
        // Apertura de turno
        entries.add(
          AuditLogEntry(
            id: 'open_${c.id}',
            timestamp: c.openedAt,
            userId: c.userId,
            userName: userNames[c.userId] ?? 'Usuario',
            type: AuditEventType.cashClose,
            title: 'Apertura de turno',
            subtitle: 'Fondo inicial registrado',
            amountLabel: MoneyUtils.formatCents(c.openingFloatCents),
          ),
        );

        // Cierre de turno
        if (c.closedAt != null) {
          final closerId = c.closedBy ?? c.userId;
          final diff = c.differenceCents ?? 0;
          final diffText = diff == 0
              ? 'Cuadró perfecto'
              : diff > 0
                  ? 'Sobrante ${MoneyUtils.formatCents(diff)}'
                  : 'Faltante ${MoneyUtils.formatCents(diff.abs())}';

          entries.add(
            AuditLogEntry(
              id: 'close_${c.id}',
              timestamp: c.closedAt!,
              userId: closerId,
              userName: userNames[closerId] ?? 'Usuario',
              type: AuditEventType.cashClose,
              title: 'Corte de caja cerrado',
              subtitle: '$diffText · ${c.salesCount} ventas',
              amountLabel: MoneyUtils.formatCents(c.countedCashCents ?? 0),
              isWarning: diff < 0,
            ),
          );
        }
      }

      // Cambios de fondo inicial
      final floatQuery = _db.select(_db.cashFloatChanges)
        ..orderBy([(f) => OrderingTerm.desc(f.changedAt)])
        ..limit(limit);
      if (filterUserId != null && filterUserId.isNotEmpty) {
        floatQuery.where((f) => f.userId.equals(filterUserId));
      }

      final floatChanges = await floatQuery.get();
      for (final fc in floatChanges) {
        entries.add(
          AuditLogEntry(
            id: 'float_${fc.id}',
            timestamp: fc.changedAt,
            userId: fc.userId,
            userName: userNames[fc.userId] ?? 'Usuario',
            type: AuditEventType.cashClose,
            title: 'Cambio de fondo inicial',
            subtitle: '${MoneyUtils.formatCents(fc.fromCents)} → ${MoneyUtils.formatCents(fc.toCents)} · ${fc.reason}',
            amountLabel: MoneyUtils.formatCents(fc.toCents),
            isWarning: true,
          ),
        );
      }
    }

    // Ordenar cronológicamente del más reciente al más antiguo
    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries.take(limit).toList();
  }
}