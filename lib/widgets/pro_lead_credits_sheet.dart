import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/workdo_sync_service.dart';

class ProLeadCreditsSheet extends StatelessWidget {
  const ProLeadCreditsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ProLeadCreditsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;
    final syncService = WorkDoSyncService();

    return ListenableBuilder(
      listenable: syncService,
      builder: (context, _) {
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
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
              // Handle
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

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.mode3ProBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.workspace_premium_rounded, color: AppColors.mode3ProAccent, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pro Growth & Lead Hub',
                            style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w900),
                          ),
                          const Text(
                            'For Engineers, Architects & Interior Designers',
                            style: TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.deepEspresso,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded, color: AppColors.warmOchre, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${syncService.proLeadCreditsBalance} Leads',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 1. Boost Profile to #1 Toggle Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.burntTerracotta.withValues(alpha: 0.15),
                      AppColors.warmOchre.withValues(alpha: 0.15),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: AppColors.burntTerracotta,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.trending_up_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Boost Profile to #1',
                                style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.warmOchre,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '3X CLIENT VIEWS',
                                  style: TextStyle(color: AppColors.deepEspresso, fontSize: 9, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            syncService.isProProfileBoosted
                                ? 'Active: Ranked #1 in Gwalior search results'
                                : 'Pin your firm to top placement across Gwalior',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: syncService.isProProfileBoosted,
                      activeThumbColor: AppColors.burntTerracotta,
                      onChanged: (val) {
                        syncService.toggleProProfileBoost();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              syncService.isProProfileBoosted
                                  ? 'Profile Boost Activated! Ranked #1 in Gwalior.'
                                  : 'Profile Boost Paused.',
                            ),
                            backgroundColor: AppColors.burntTerracotta,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'BUY DIRECT CLIENT RFQ LEADS',
                style: const TextStyle(
                  color: AppColors.mutedTaupe,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),

              // Lead Packs List
              Expanded(
                child: ListView.separated(
                  itemCount: syncService.leadCreditPacks.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final pack = syncService.leadCreditPacks[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF262320) : AppColors.warmAlabaster,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: pack.isPopular ? AppColors.burntTerracotta : AppColors.borderWarm,
                          width: pack.isPopular ? 2.0 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      pack.title,
                                      style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800),
                                    ),
                                    if (pack.bonusBadge != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.burntTerracotta,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          pack.bonusBadge!,
                                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pack.description,
                                  style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      AppState.formatCurrency(pack.priceInr),
                                      style: const TextStyle(
                                        color: AppColors.burntTerracotta,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${pack.leadCredits} Client RFQ Leads)',
                                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11, fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              syncService.buyProLeadPack(pack);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Purchased ${pack.title}! +${pack.leadCredits} Leads added to balance.'),
                                  backgroundColor: AppColors.statusOnlineSuccess,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pack.isPopular ? AppColors.burntTerracotta : AppColors.deepEspresso,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Buy Now', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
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
      },
    );
  }
}
