import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/daily_worker_model.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/customer_payment_checkout_sheet.dart';

class DailyTabView extends StatefulWidget {
  const DailyTabView({super.key});

  @override
  State<DailyTabView> createState() => _DailyTabViewState();
}

class _DailyTabViewState extends State<DailyTabView> {
  final WorkDoSyncService _syncService = WorkDoSyncService();

  String _selectedRoleFilter = 'All';
  String _selectedShiftFilter = 'All';
  String _selectedSizeFilter = 'All';

  final List<String> _roleFilters = ['All', 'Home Cook', 'Daily Maid', 'Babysitter', 'Elderly Care'];
  final List<String> _shiftFilters = ['All', 'Morning', 'Evening', 'Full Day'];
  final List<String> _sizeFilters = ['All', '1-2 Members', '3-4 Members', '5+ Members'];

  List<DailyWorkerModel> get _filteredWorkers {
    return _syncService.dailyWorkers.where((w) {
      if (_selectedRoleFilter != 'All' && w.role != _selectedRoleFilter) return false;
      if (_selectedShiftFilter != 'All' && !w.shiftTiming.contains(_selectedShiftFilter)) return false;
      if (_selectedSizeFilter != 'All' && w.householdSizeFit != _selectedSizeFilter) return false;
      return true;
    }).toList();
  }

  void _showTrialBookingModal(DailyWorkerModel worker) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final modalBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          decoration: BoxDecoration(
            color: modalBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Book 3-Day Paid Trial',
                        style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Test service before monthly commitment',
                        style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.mode2DailyBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${AppState.formatCurrency(199)} Trial Fee',
                      style: const TextStyle(color: AppColors.mode2DailyText, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Worker Overview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.softSand,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.mode2DailyBg,
                      child: const Icon(Icons.person_outline_rounded, color: AppColors.mode2DailyText, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            worker.name,
                            style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${AppState.getLocalizedServiceName(worker.role)} • ${worker.experience}',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                          ),
                          Text(
                            'Monthly: ${AppState.formatCurrency(worker.monthlySalary)}/mo after trial',
                            style: const TextStyle(color: AppColors.deepEspresso, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Trust Guarantee Badge
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.statusOnlineSuccess.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: AppColors.statusOnlineSuccess, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Free Replacement Guarantee',
                            style: TextStyle(color: AppColors.statusOnlineSuccess, fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          Text(
                            'If not 100% satisfied during 3-day trial, get an immediate free replacement worker.',
                            style: TextStyle(color: AppColors.deepEspresso, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              CustomButton(
                text: 'Confirm 3-Day Trial Booking • ${AppState.formatCurrency(199)}',
                icon: Icons.check_circle_rounded,
                onPressed: () {
                  Navigator.pop(context);
                  CustomerPaymentCheckoutSheet.show(
                    context,
                    orderId: 'TRL-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
                    serviceTitle: '3-Day Staff Trial (${worker.name} • ${AppState.getLocalizedServiceName(worker.role)})',
                    customerName: 'Aditya Sharma',
                    hardwareHubAmount: 0,
                    platformFee: 99,
                    workerLabourAmount: 100,
                    onPaymentComplete: () {
                      _syncService.book3DayTrial(worker);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('3-Day Trial with ${worker.name} booked successfully! Worker will arrive tomorrow.'),
                          backgroundColor: AppColors.statusOnlineSuccess,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  );
                },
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
    final cardBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return ValueListenableBuilder<AppRegion>(
      valueListenable: AppState.currentRegionNotifier,
      builder: (context, region, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Mode 2 Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mode2DailyBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.mode2DailyText.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.mode2DailyText,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                region == AppRegion.india ? 'WorkDo Daily' : 'WorkDo Recurring Staff',
                                style: const TextStyle(
                                  color: AppColors.mode2DailyText,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '3-Day Trial @ ${AppState.formatCurrency(199)}',
                                  style: const TextStyle(
                                    color: AppColors.mode2DailyText,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppState.isHinglish
                                ? 'Cooks, Maids, Babysitters • Pehle 3 din trial lo, fir monthly contract'
                                : 'Verified domestic staff with 3-day paid trial & free replacement guarantee',
                            style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Smart Filters: Service Role
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _roleFilters.map((r) {
                    final isSelected = _selectedRoleFilter == r;
                    final displayLabel = r == 'All' ? 'All' : AppState.getLocalizedServiceName(r);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(displayLabel),
                    selected: isSelected,
                    selectedColor: AppColors.mode2DailyText,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : fg,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    ),
                    backgroundColor: cardBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    side: BorderSide(color: isSelected ? AppColors.mode2DailyText : AppColors.borderWarm),
                    onSelected: (val) => setState(() => _selectedRoleFilter = r),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 10),

          // Secondary Filters: Shift Timing & Household Size
          Row(
            children: [
              // Shift timing dropdown
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedShiftFilter,
                      isExpanded: true,
                      dropdownColor: cardBg,
                      items: _shiftFilters.map((s) {
                        return DropdownMenuItem(value: s, child: Text('Shift: $s', style: TextStyle(fontSize: 12, color: fg)));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedShiftFilter = val!),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Household size dropdown
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedSizeFilter,
                      isExpanded: true,
                      dropdownColor: cardBg,
                      items: _sizeFilters.map((s) {
                        return DropdownMenuItem(value: s, child: Text('Size: $s', style: TextStyle(fontSize: 12, color: fg)));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedSizeFilter = val!),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Worker Directory Cards
          Text(
            '${_filteredWorkers.length} VERIFIED WORKERS IN GWALIOR',
            style: const TextStyle(
              color: AppColors.mutedTaupe,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredWorkers.length,
            itemBuilder: (context, index) {
              final w = _filteredWorkers[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderWarm),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.mode2DailyBg,
                          child: const Icon(Icons.person_rounded, color: AppColors.mode2DailyText, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    w.name,
                                    style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.verified_rounded, size: 16, color: AppColors.statusOnlineSuccess),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${AppState.getLocalizedServiceName(w.role)} • ${w.experience} • ${w.locationArea}',
                                style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.star_rounded, color: AppColors.warmOchre, size: 15),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${w.rating} (${w.reviewsCount} reviews)',
                                    style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '• ${w.distanceKm} km away',
                                    style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AppState.formatCurrency(w.monthlySalary),
                              style: const TextStyle(
                                color: AppColors.deepEspresso,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Text('/month', style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Specialities Chips
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: w.specialities.map((spec) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.softSand,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            spec,
                            style: const TextStyle(fontSize: 11, color: AppColors.deepEspresso, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 12),
                    Divider(color: AppColors.borderWarm),
                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.security_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                            const SizedBox(width: 4),
                            Text(
                              'Aadhaar + Police Checked',
                              style: const TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showTrialBookingModal(w),
                          icon: const Icon(Icons.calendar_today_rounded, size: 14),
                          label: Text('Book 3-Day Trial (${AppState.formatCurrency(199)})'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.mode2DailyText,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
      },
    );
  }
}
