import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';

class GlobalRegionSelectorSheet extends StatelessWidget {
  const GlobalRegionSelectorSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const GlobalRegionSelectorSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return ValueListenableBuilder<AppRegion>(
      valueListenable: AppState.currentRegionNotifier,
      builder: (context, activeRegion, _) {
        return Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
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
              const SizedBox(height: 18),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Global Region & Currency',
                        style: TextStyle(
                          color: fg,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Adapts service titles, billing currency & safety fee',
                        style: TextStyle(
                          color: AppColors.mutedTaupe,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.mode1InstantBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      AppState.currentRegionConfig.flagEmoji,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Region Cards
              Expanded(
                child: ListView(
                  children: AppRegion.values.map((region) {
                    final cfg = AppState.regionConfigs[region]!;
                    final isSelected = activeRegion == region;

                    String sampleTerms;
                    switch (region) {
                      case AppRegion.india:
                        sampleTerms = 'Plumber Mistri • 1-Day Labour • House Maid';
                        break;
                      case AppRegion.usa:
                        sampleTerms = 'Master Plumber • Day Laborer • Housekeeper';
                        break;
                      case AppRegion.uae:
                        sampleTerms = 'Plumbing Tech • Handyman • Verified Maid';
                        break;
                      case AppRegion.uk:
                        sampleTerms = 'Gas/Plumber • Tradesperson • Housekeeper';
                        break;
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () {
                          AppState.setRegion(region);
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Switched to ${cfg.flagEmoji} ${cfg.name} (${cfg.currencyCode}). Services and pricing adapted.',
                              ),
                              backgroundColor: AppColors.burntTerracotta,
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark ? AppColors.burntTerracotta.withValues(alpha: 0.2) : AppColors.softSand)
                                : (isDark ? const Color(0xFF262320) : AppColors.warmAlabaster),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? AppColors.burntTerracotta : AppColors.borderWarm,
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(cfg.flagEmoji, style: const TextStyle(fontSize: 28)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          cfg.name,
                                          style: TextStyle(
                                            color: fg,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isSelected ? AppColors.burntTerracotta : AppColors.deepEspresso,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '${cfg.currencyCode} (${cfg.currencySymbol})',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      sampleTerms,
                                      style: const TextStyle(
                                        color: AppColors.mutedTaupe,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Safety Fee: ${cfg.safetyFeeFormatted} per booking',
                                      style: TextStyle(
                                        color: isSelected ? AppColors.burntTerracotta : AppColors.mutedTaupe,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle_rounded, color: AppColors.burntTerracotta, size: 22)
                              else
                                const Icon(Icons.chevron_right_rounded, color: AppColors.mutedTaupe, size: 20),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softSand,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: AppColors.warmOchre, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Currency conversion and service terminologies update instantly in real-time across all views.',
                        style: TextStyle(color: AppColors.deepEspresso, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
