import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/views/customer/tabs/daily_tab_view.dart';
import 'package:workdo/views/customer/tabs/instant_tab_view.dart';
import 'package:workdo/views/customer/tabs/pro_tab_view.dart';
import 'package:workdo/widgets/global_region_selector_sheet.dart';
import 'package:workdo/widgets/gwalior_location_picker_sheet.dart';

class CustomerRootView extends StatefulWidget {
  const CustomerRootView({super.key});

  @override
  State<CustomerRootView> createState() => _CustomerRootViewState();
}

class _CustomerRootViewState extends State<CustomerRootView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final WorkDoSyncService _syncService = WorkDoSyncService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openLocationPicker() {
    GwaliorLocationPickerSheet.show(context);
  }

  void _showProfileModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final cardBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.burntTerracotta,
                child: const Text('AS', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 10),
              Text('Aditya Sharma', style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('+91 98260 55443 • Gwalior', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 13)),
              const SizedBox(height: 14),
              // Theme toggle
              ValueListenableBuilder<bool>(
                valueListenable: AppState.isDarkModeNotifier,
                builder: (context, isDarkMode, _) {
                  return SwitchListTile(
                    value: isDarkMode,
                    activeThumbColor: AppColors.burntTerracotta,
                    onChanged: (val) => AppState.toggleTheme(),
                    title: Text('Dark Charcoal Theme', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
                  );
                },
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  AppState.setRole(AppRole.partner);
                },
                icon: const Icon(Icons.handyman_rounded, size: 16),
                label: const Text('Switch to Worker Partner Mode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deepEspresso,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 46),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final headerBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top Header: Location, Active Order Pill, Language & Profile
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: headerBg,
                border: Border(bottom: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.borderWarm)),
              ),
              child: Row(
                children: [
                  // Location selector
                  Expanded(
                    child: GestureDetector(
                      onTap: _openLocationPicker,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.mode1InstantBg,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on_rounded, color: AppColors.burntTerracotta, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'HYPERLOCAL ZONE',
                                      style: TextStyle(
                                        color: AppColors.mutedTaupe,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: fg),
                                  ],
                                ),
                                ValueListenableBuilder<String>(
                                  valueListenable: AppState.currentLocationNotifier,
                                  builder: (context, loc, _) {
                                    return Text(
                                      loc,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: fg,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Active Order Pill (if any)
                  ListenableBuilder(
                    listenable: _syncService,
                    builder: (context, _) {
                      if (_syncService.activeInstantJob != null) {
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.mode1InstantBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.burntTerracotta),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.flash_on_rounded, size: 14, color: AppColors.burntTerracotta),
                              SizedBox(width: 4),
                              Text('Active Job', style: TextStyle(color: AppColors.burntTerracotta, fontSize: 11, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),

                  // Global Region & Currency Switcher Chip
                  ValueListenableBuilder<AppRegion>(
                    valueListenable: AppState.currentRegionNotifier,
                    builder: (context, region, _) {
                      final cfg = AppState.currentRegionConfig;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () => GlobalRegionSelectorSheet.show(context),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.softSand,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borderWarm),
                            ),
                            child: Row(
                              children: [
                                Text(cfg.flagEmoji, style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 4),
                                Text(
                                  cfg.currencySymbol.trim(),
                                  style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(width: 2),
                                Icon(Icons.arrow_drop_down_rounded, size: 16, color: fg),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Profile Icon
                  GestureDetector(
                    onTap: _showProfileModal,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.burntTerracotta,
                      child: const Text('AS', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),

            // 2. 3-Mode Tab Bar (Dynamically Adapting to Global Region)
            ValueListenableBuilder<AppRegion>(
              valueListenable: AppState.currentRegionNotifier,
              builder: (context, region, _) {
                return Container(
                  decoration: BoxDecoration(
                    color: headerBg,
                    border: Border(bottom: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.borderWarm)),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppColors.burntTerracotta,
                    indicatorWeight: 3.5,
                    labelColor: AppColors.burntTerracotta,
                    unselectedLabelColor: AppColors.mutedTaupe,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, fontFamily: 'Roboto'),
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.flash_on_rounded, size: 18),
                        text: region == AppRegion.india ? 'Instant' : 'Rapid Fix',
                      ),
                      Tab(
                        icon: const Icon(Icons.calendar_month_rounded, size: 18),
                        text: region == AppRegion.india ? 'Daily Staff' : 'Recurring Help',
                      ),
                      Tab(
                        icon: const Icon(Icons.architecture_rounded, size: 18),
                        text: region == AppRegion.india ? 'Pro Projects' : 'Pro Contracts',
                      ),
                    ],
                  ),
                );
              },
            ),

            // 3. Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  InstantTabView(),
                  DailyTabView(),
                  ProTabView(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
