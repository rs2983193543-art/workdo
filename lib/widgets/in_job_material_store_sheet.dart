import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/workdo_sync_service.dart';

import 'package:workdo/widgets/customer_payment_checkout_sheet.dart';

class InJobMaterialStoreSheet extends StatefulWidget {
  final String requestedByRole; // 'Customer (Aditya)' or 'Partner (Rameshwar Sharma)'

  const InJobMaterialStoreSheet({
    super.key,
    required this.requestedByRole,
  });

  static void show(BuildContext context, {required String requestedByRole}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => InJobMaterialStoreSheet(requestedByRole: requestedByRole),
    );
  }

  @override
  State<InJobMaterialStoreSheet> createState() => _InJobMaterialStoreSheetState();
}

class _InJobMaterialStoreSheetState extends State<InJobMaterialStoreSheet> {
  final WorkDoSyncService _syncService = WorkDoSyncService();
  String _selectedCategory = 'All';
  final Map<String, int> _itemQuantities = {};

  final List<String> _categories = const ['All', 'Plumbing', 'Electrical', 'Paints', 'Hardware'];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    final filteredItems = _selectedCategory == 'All'
        ? _syncService.materialCatalog
        : _syncService.materialCatalog.where((i) => i.category == _selectedCategory).toList();

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.mode1InstantBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.burntTerracotta, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'In-Job Material Store',
                          style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.statusOnlineSuccess,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '15-MIN DISPATCH',
                            style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Direct delivery from Gwalior verified hardware partners',
                      style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Affiliate Notice Banner (10% partner commission tracking)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.softSand,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderWarm),
            ),
            child: Row(
              children: [
                const Icon(Icons.handshake_rounded, size: 16, color: AppColors.burntTerracotta),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'WorkDo guarantees genuine MRP rates. 10% affiliate store commission auto-credited to WorkDo Revenue HQ.',
                    style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.burntTerracotta,
                    backgroundColor: isDark ? const Color(0xFF262320) : AppColors.softSand,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : fg,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedCategory = cat);
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 14),

          // Catalog List
          Expanded(
            child: ListView.separated(
              itemCount: filteredItems.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = filteredItems[index];
                final qty = _itemQuantities[item.id] ?? 1;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF262320) : AppColors.warmAlabaster,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.softSand,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: AppColors.burntTerracotta, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.brand} • ${item.partnerStoreName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  AppState.formatCurrency(item.priceInr),
                                  style: const TextStyle(
                                    color: AppColors.burntTerracotta,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  ' / ${item.unit}',
                                  style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Order Button
                      ElevatedButton.icon(
                        onPressed: () {
                          final totalMaterialCost = item.priceInr * qty;
                          Navigator.pop(context);
                          CustomerPaymentCheckoutSheet.show(
                            context,
                            orderId: 'MAT-${DateTime.now().millisecondsSinceEpoch % 100000}',
                            serviceTitle: 'Hardware: ${item.name} (${item.brand})',
                            customerName: widget.requestedByRole.contains('Partner')
                                ? 'Rameshwar Sharma (On-site Partner)'
                                : 'Aditya (Thatipur Customer)',
                            hardwareHubAmount: totalMaterialCost,
                            platformFee: 19,
                            workerLabourAmount: 0,
                            onPaymentComplete: () {
                              _syncService.orderMaterial(
                                item: item,
                                quantity: qty,
                                requestedByRole: widget.requestedByRole,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Order Dispatched! "${item.name}" arriving in 15 mins. (10% affiliate commission logged)',
                                  ),
                                  backgroundColor: AppColors.statusOnlineSuccess,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          );
                        },
                        icon: const Icon(Icons.flash_on_rounded, size: 14),
                        label: const Text('Order Now'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.burntTerracotta,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
