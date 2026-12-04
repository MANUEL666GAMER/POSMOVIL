import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/pos_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../data/audit_repository.dart';

class AuditScreen extends ConsumerStatefulWidget {
  final String? initialUserId;

  const AuditScreen({super.key, this.initialUserId});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  String? _selectedUserId;
  AuditEventType _selectedType = AuditEventType.all;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.initialUserId;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportCsv(List<AuditLogEntry> logs) async {
    if (logs.isEmpty) return;
    final buffer = StringBuffer();
    buffer.writeln('Fecha,Hora,Usuario,Tipo,Movimiento,Detalle,Monto');

    for (final item in logs) {
      final date = DateFormat('yyyy-MM-dd').format(item.timestamp);
      final time = DateFormat('HH:mm:ss').format(item.timestamp);
      final typeName = switch (item.type) {
        AuditEventType.sale => 'Venta',
        AuditEventType.inventory => 'Inventario',
        AuditEventType.cashClose => 'Caja',
        _ => 'Otro',
      };
      final cleanTitle = item.title.replaceAll(',', ' ');
      final cleanSub = item.subtitle.replaceAll(',', ' ');
      final cleanAmount = (item.amountLabel ?? '').replaceAll(',', '');
      buffer.writeln('$date,$time,${item.userName},$typeName,$cleanTitle,$cleanSub,$cleanAmount');
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/auditoria_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv');
    await file.writeAsString(buffer.toString());
    await Share.shareXFiles([XFile(file.path)], text: 'Bitácora de Auditoría');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    final users = ref.watch(usersListProvider).valueOrNull ?? [];
    final repo = ref.watch(auditRepositoryProvider);

    return FutureBuilder<List<AuditLogEntry>>(
      future: repo.getAuditLogs(
        filterUserId: _selectedUserId,
        filterType: _selectedType,
      ),
      builder: (context, snap) {
        final allLogs = snap.data ?? [];
        final filteredLogs = _searchQuery.trim().isEmpty
            ? allLogs
            : allLogs.where((e) {
                final q = _searchQuery.toLowerCase();
                return e.title.toLowerCase().contains(q) ||
                    e.subtitle.toLowerCase().contains(q) ||
                    e.userName.toLowerCase().contains(q);
              }).toList();

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 68,
            title: const Text('Auditoría'),
            actions: [
              if (filteredLogs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => _exportCsv(filteredLogs),
                    icon: const Icon(Icons.download_rounded, size: 20),
                    label: const Text('Exportar', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  // Barra de búsqueda y filtros
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Buscar por producto, motivo o usuario...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: c.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: c.line),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Filtro por tipo de movimiento
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterPill(
                                label: 'Todos',
                                selected: _selectedType == AuditEventType.all,
                                onTap: () => setState(() => _selectedType = AuditEventType.all),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'Ventas',
                                selected: _selectedType == AuditEventType.sale,
                                onTap: () => setState(() => _selectedType = AuditEventType.sale),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'Inventario',
                                selected: _selectedType == AuditEventType.inventory,
                                onTap: () => setState(() => _selectedType = AuditEventType.inventory),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'Caja y cortes',
                                selected: _selectedType == AuditEventType.cashClose,
                                onTap: () => setState(() => _selectedType = AuditEventType.cashClose),
                              ),
                            ],
                          ),
                        ),

                        // Filtro por usuario
                        if (users.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _FilterPill(
                                  label: 'Todos los usuarios',
                                  selected: _selectedUserId == null,
                                  onTap: () => setState(() => _selectedUserId = null),
                                ),
                                ...users.map((u) => Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: _FilterPill(
                                        label: u.name,
                                        selected: _selectedUserId == u.id,
                                        onTap: () => setState(() => _selectedUserId = u.id),
                                      ),
                                    )),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Lista cronológica
                  Expanded(
                    child: snap.connectionState == ConnectionState.waiting
                        ? const LoadingView()
                        : filteredLogs.isEmpty
                            ? EmptyView(
                                icon: Icons.history_toggle_off_rounded,
                                title: 'Sin movimientos registrados',
                                subtitle: 'Aquí aparecerán las ventas, ajustes de inventario y cortes de caja.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                itemCount: filteredLogs.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final item = filteredLogs[index];
                                  return _AuditLogCard(entry: item);
                                },
                              ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.pos;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: selected ? c.brandDark : c.ink,
        ),
      ),
      selected: selected,
      selectedColor: c.brandSoft,
      onSelected: (_) => onTap(),
    );
  }
}

class _AuditLogCard extends StatelessWidget {
  final AuditLogEntry entry;
  const _AuditLogCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final c = context.pos;

    final (icon, bgColor, iconColor) = switch (entry.type) {
      AuditEventType.sale => entry.isWarning
          ? (Icons.cancel_rounded, c.dangerSoft, c.danger)
          : (Icons.point_of_sale_rounded, c.brandSoft, c.brand),
      AuditEventType.inventory => entry.isWarning
          ? (Icons.warning_amber_rounded, c.accentSoft, c.accentDark)
          : (Icons.inventory_2_rounded, c.infoSoft, c.info),
      AuditEventType.cashClose => entry.isWarning
          ? (Icons.edit_note_rounded, c.accentSoft, c.accentDark)
          : (Icons.receipt_long_rounded, c.brandSoft, c.brandDark),
      _ => (Icons.history_rounded, c.canvas, c.muted),
    };

    final timeFormatted = DateFormat('d MMM · h:mm a').format(entry.timestamp);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: c.cardBorder ?? Border.all(color: c.line),
        boxShadow: c.shadowCard,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: c.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.subtitle,
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.person_rounded, size: 15, color: c.faint),
                    const SizedBox(width: 4),
                    Text(
                      entry.userName,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.ink),
                    ),
                    Text(
                      '  ·  $timeFormatted',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (entry.amountLabel != null) ...[
            const SizedBox(width: 8),
            Text(
              entry.amountLabel!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: entry.isWarning ? c.danger : c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}