import 'package:flutter/material.dart';

import '../../core/constants/app_routes.dart';
import '../../core/services/cart_service.dart';
import '../../core/services/catalog_repository.dart';
import '../../core/services/lists_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/list_model.dart';

/// Pantalla de detalle de una lista guardada.
///
/// Recibe el ID de la lista por argumentos de ruta:
/// `Navigator.pushNamed(context, AppRoutes.listDetail, arguments: listId);`
///
/// Acciones disponibles:
/// - **Cotizar de nuevo**: carga los items en el carrito y abre Comparativa.
/// - **Duplicar**: crea una nueva lista con los mismos items.
/// - **Eliminar**: borra la lista del disco.
class ListDetailScreen extends StatelessWidget {
  const ListDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final listId = ModalRoute.of(context)?.settings.arguments as String?;

    return Scaffold(
      body: ValueListenableBuilder<List<ShoppingListModel>>(
        valueListenable: ListsService.instance.lists,
        builder: (_, allLists, __) {
          // Buscamos la lista en cada rebuild para reflejar cambios en vivo.
          final list = allLists
              .where((l) => l.id == listId)
              .cast<ShoppingListModel?>()
              .firstWhere((l) => l != null, orElse: () => null);

          if (list == null) {
            return _NotFoundView(onBack: () => Navigator.pop(context));
          }

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                _Header(
                  title: list.name,
                  onBack: () => Navigator.pop(context),
                  onDelete: () => _confirmDelete(context, list),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      _StatsCard(list: list),
                      const SizedBox(height: 20),
                      const Text('Productos', style: AppTextStyles.title),
                      const SizedBox(height: 12),
                      ...list.items.map(
                            (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ItemRow(item: item),
                        ),
                      ),
                      if (list.history.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        const Text('Historial', style: AppTextStyles.title),
                        const SizedBox(height: 12),
                        ...list.history.reversed.map(
                              (record) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _HistoryRow(record: record),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _ActionBar(
                  onUseAgain: () => _useAgain(context, list),
                  onDuplicate: () => _duplicate(context, list),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _useAgain(BuildContext context, ShoppingListModel list) {
    // Cargamos los items de esta lista al carrito (reemplazando lo que haya)
    // y vamos directo a la comparativa.
    CartService.instance.replaceWith(list);
    Navigator.pushNamed(context, AppRoutes.comparison);
  }

  Future<void> _duplicate(
      BuildContext context,
      ShoppingListModel list,
      ) async {
    final newList = list.duplicate(
      newId: ListsService.generateId(),
      newName: '${list.name} (copia)',
    );
    await ListsService.instance.upsert(newList);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Lista duplicada: ${newList.name}'),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ShoppingListModel list) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('¿Eliminar lista?'),
        content: Text(
          'Se eliminará "${list.name}" y todo su historial. Esta acción no se puede deshacer.',
          style: AppTextStyles.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              await ListsService.instance.delete(list.id);
              if (!ctx.mounted) return;
              Navigator.pop(ctx); // cierra dialog
              if (!context.mounted) return;
              Navigator.pop(context); // sale del detail
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(120, 44),
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }
}

class _NotFoundView extends StatelessWidget {
  final VoidCallback onBack;
  const _NotFoundView({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 56, color: AppColors.textTertiary),
              const SizedBox(height: 16),
              const Text('Lista no encontrada',
                  style: AppTextStyles.title),
              const SizedBox(height: 24),
              ElevatedButton(onPressed: onBack, child: const Text('Volver')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback onDelete;

  const _Header({
    required this.title,
    required this.onBack,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          Material(
            color: AppColors.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onBack,
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.soft,
                ),
                child: const Icon(Icons.arrow_back,
                    size: 20, color: AppColors.textPrimary),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.headline,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: AppColors.danger),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final ShoppingListModel list;
  const _StatsCard({required this.list});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F2937), Color(0xFF0F1F19)],
        ),
        boxShadow: AppShadows.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined,
                  size: 16, color: AppColors.success),
              const SizedBox(width: 6),
              Text(
                'TOTAL AHORRADO',
                style: AppTextStyles.eyebrow.copyWith(
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.mxn(list.totalSaved),
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Veces usada',
                  value: '${list.timesUsed}',
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Productos',
                  value: '${list.items.length}',
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Total gastado',
                  value: CurrencyFormatter.mxn(list.totalSpent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            color: Color(0xFFB7BCC6),
            fontSize: 11,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final ShoppingListItem item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accentBlueSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.product.icon,
                color: AppColors.charcoal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.title.copyWith(fontSize: 14),
                ),
                Text(
                      () {
                    final p = CatalogRepository.instance
                        .minPriceFor(item.product.id);
                    if (p == null) return 'Sin precio';
                    return 'desde ${CurrencyFormatter.mxn(p)}';
                  }(),
                  style:
                  AppTextStyles.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.softGray,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'x${item.quantity}',
              style: AppTextStyles.title.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final PurchaseRecord record;
  const _HistoryRow({required this.record});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.check, color: AppColors.success),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.storeName,
                  style: AppTextStyles.title.copyWith(fontSize: 14),
                ),
                Text(
                  _formatDate(record.date),
                  style: AppTextStyles.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.mxn(record.amountPaid),
                style: AppTextStyles.title.copyWith(fontSize: 14),
              ),
              if (record.savings > 0)
                Text(
                  '-${CurrencyFormatter.mxn(record.savings)}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inDays == 0) return 'Hoy';
    if (diff.inDays == 1) return 'Ayer';
    if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
    return '${d.day}/${d.month}/${d.year}';
  }
}

class _ActionBar extends StatelessWidget {
  final VoidCallback onUseAgain;
  final VoidCallback onDuplicate;

  const _ActionBar({
    required this.onUseAgain,
    required this.onDuplicate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.soft,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDuplicate,
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Duplicar'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: onUseAgain,
                  icon: const Icon(Icons.shopping_cart, size: 18),
                  label: const Text('Usar de nuevo'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}