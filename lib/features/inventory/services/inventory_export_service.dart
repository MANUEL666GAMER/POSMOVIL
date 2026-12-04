import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/app_database.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/utils/money.dart';

class InventoryExportService {
  static String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static Future<void> exportAndShare({
    required List<Product> products,
    required Map<String, int> stockByProductId,
    required AppRole userRole,
    User? user,
  }) async {
    if (products.isEmpty) return;

    final canViewCosts = user != null
        ? PermissionService.canUser(user, AppPermission.viewCosts)
        : PermissionService.can(userRole, AppPermission.viewCosts);
    final buffer = StringBuffer();

    // BOM UTF-8 para que Excel abra acentos y "ñ" correctamente
    buffer.write('\uFEFF');

    if (canViewCosts) {
      buffer.writeln(
        'Producto,Tipo de venta,Existencia actual,Stock mínimo,Estado,Precio venta,Costo unitario,Valor en inventario',
      );
    } else {
      buffer.writeln(
        'Producto,Tipo de venta,Existencia actual,Stock mínimo,Estado,Precio venta',
      );
    }

    int totalValueCents = 0;
    int lowStockCount = 0;

    for (final p in products) {
      final isWeight = p.saleType == 'weight';
      final int rawStock = stockByProductId[p.id] ?? 0;
      final int rawMin = p.minStock;

      final stockFormatted = isWeight
          ? '${(rawStock / 1000).toStringAsFixed(2)} kg'
          : '$rawStock pzas';
      final minFormatted = isWeight
          ? '${(rawMin / 1000).toStringAsFixed(2)} kg'
          : '$rawMin pzas';

      final String status;
      if (rawStock <= 0) {
        status = 'Agotado';
        lowStockCount++;
      } else if (rawStock <= rawMin) {
        status = 'Por acabarse';
        lowStockCount++;
      } else {
        status = 'Disponible';
      }

      final priceFormatted = MoneyUtils.formatCents(p.priceCents);

      if (canViewCosts) {
        final int costCents = p.costCents ?? 0;
        final int itemValueCents = isWeight
            ? ((rawStock / 1000) * costCents).round()
            : rawStock * costCents;
        totalValueCents += itemValueCents;

        buffer.writeln([
          _escapeCsv(p.name),
          isWeight ? 'Por kilo' : 'Por pieza',
          _escapeCsv(stockFormatted),
          _escapeCsv(minFormatted),
          status,
          _escapeCsv(priceFormatted),
          _escapeCsv(MoneyUtils.formatCents(costCents)),
          _escapeCsv(MoneyUtils.formatCents(itemValueCents)),
        ].join(','));
      } else {
        buffer.writeln([
          _escapeCsv(p.name),
          isWeight ? 'Por kilo' : 'Por pieza',
          _escapeCsv(stockFormatted),
          _escapeCsv(minFormatted),
          status,
          _escapeCsv(priceFormatted),
        ].join(','));
      }
    }

    buffer.writeln();
    buffer.writeln('Total de productos,${products.length}');
    buffer.writeln('Productos agotados o por acabarse,$lowStockCount');
    if (canViewCosts) {
      buffer.writeln(
        'Valor total del inventario,${_escapeCsv(MoneyUtils.formatCents(totalValueCents))}',
      );
    }

    final dir = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = File('${dir.path}/inventario_$timestamp.csv');
    await file.writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Inventario al ${DateFormat('dd/MM/yyyy h:mm a').format(DateTime.now())}',
    );
  }
}