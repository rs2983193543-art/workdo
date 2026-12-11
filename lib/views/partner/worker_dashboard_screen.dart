import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/worker_service.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  final WorkerService _workerService = WorkerService();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    return ListenableBuilder(
      listenable: _workerService,
      builder: (context, _) {
        final worker = _workerService.currentWorker;
        final isOnline = _workerService.isOnline;
        final incoming = _workerService.incomingOrder;
        final countdown = _workerService.countdownSeconds;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  worker.name,
                  style: TextStyle(
                    color: fg,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Roboto',
                  ),
                ),
                Text(
                  '${worker.trade} • ${worker.gwaliorArea}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: () {
                  AppState.setRole(AppRole.customer);
                },
                icon: const Icon(Icons.swap_horiz_rounded, size: 18, color: AppColors.warmTerracotta),
                label: const Text(
                  'Customer View',
                  style: TextStyle(
                    color: AppColors.warmTerracotta,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Online / Offline Toggle Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isOnline
                          ? AppColors.success.withValues(alpha: 0.3)
                          : (isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                      width: isOnline ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isOnline ? AppColors.successLight : const Color(0xFFF3F4F6),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isOnline ? Icons.bolt_rounded : Icons.power_settings_new_rounded,
                          color: isOnline ? AppColors.success : Colors.grey,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isOnline ? "You're Online & Receiving Jobs" : "You're Offline",
                              style: TextStyle(
                                color: fg,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isOnline
                                  ? 'Active in Gwalior • Ready for dispatch'
                                  : 'Switch on to accept customer bookings',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isOnline,
                        activeThumbColor: AppColors.success,
                        onChanged: (val) => _workerService.toggleOnlineStatus(),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Incoming Order Alert Card (with 30-sec Countdown)
                if (incoming != null) ...[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2E2218) : AppColors.lightTerracotta,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.warmTerracotta, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.warmTerracotta.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.warmTerracotta,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'NEW ORDER INCOMING',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(Icons.timer_outlined, size: 16, color: AppColors.warmTerracotta),
                                const SizedBox(width: 4),
                                Text(
                                  '${countdown}s remaining',
                                  style: const TextStyle(
                                    color: AppColors.warmTerracotta,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: countdown / 30,
                            backgroundColor: Colors.white30,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.warmTerracotta),
                            minHeight: 5,
                          ),
                        ),
                        const SizedBox(height: 14),

                        Text(
                          incoming.serviceTitle,
                          style: TextStyle(
                            color: fg,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.textMuted),
                            const SizedBox(width: 6),
                            Text(
                              'Customer: ${incoming.customerName}',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.warmTerracotta),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${incoming.pickupAddress} (${incoming.distanceKm} km away)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Estimated Payout', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                Text(
                                  '₹${incoming.payout}',
                                  style: const TextStyle(
                                    color: AppColors.warmTerracotta,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: () => _workerService.declineOrder(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(color: AppColors.error),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Decline'),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: () {
                                    _workerService.acceptOrder();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Order Accepted! Route dispatched to your GPS.'),
                                        backgroundColor: AppColors.success,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Accept Order'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else if (isOnline) ...[
                  // Trigger Demo Order Simulation Button
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _workerService.triggerDemoIncomingOrder(),
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: const Text('Simulate Incoming Gwalior Order'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.warmTerracotta,
                        side: const BorderSide(color: AppColors.warmTerracotta),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 3. Today's Performance Metrics
                Text(
                  "TODAY'S PERFORMANCE",
                  style: TextStyle(
                    color: isDark ? AppColors.textMuted : AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: "Today's Earnings",
                        value: '₹${_workerService.todayEarnings}',
                        icon: Icons.currency_rupee_rounded,
                        color: AppColors.warmTerracotta,
                        cardBg: cardBg,
                        fg: fg,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Completed Jobs',
                        value: '${_workerService.todayCompletedJobs}',
                        icon: Icons.task_alt_rounded,
                        color: AppColors.success,
                        cardBg: cardBg,
                        fg: fg,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Partner Rating',
                        value: '${worker.rating} ⭐',
                        icon: Icons.star_rounded,
                        color: const Color(0xFFF59E0B),
                        cardBg: cardBg,
                        fg: fg,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Acceptance Rate',
                        value: '98%',
                        icon: Icons.thumb_up_rounded,
                        color: AppColors.info,
                        cardBg: cardBg,
                        fg: fg,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // 4. Verification Badge & Partner Guarantee
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppColors.successLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.verified_user_rounded, color: AppColors.success, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WorkDo Safe™ Certified Partner',
                              style: TextStyle(
                                color: AppColors.success,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ID: ${worker.id} • Background verified in Gwalior',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 5. Recent Completed Jobs in Gwalior
                Text(
                  'RECENT COMPLETED JOBS (GWALIOR)',
                  style: TextStyle(
                    color: isDark ? AppColors.textMuted : AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 10),

                _buildJobHistoryItem(
                  service: 'Switchboard Repair',
                  customer: 'Vikram Singh',
                  location: 'Lashkar, Gwalior',
                  time: '12:30 PM Today',
                  payout: '₹299',
                  fg: fg,
                  cardBg: cardBg,
                  isDark: isDark,
                ),
                _buildJobHistoryItem(
                  service: 'Ceiling Fan Installation',
                  customer: 'Pooja Agarwal',
                  location: 'City Center, Gwalior',
                  time: '10:15 AM Today',
                  payout: '₹349',
                  fg: fg,
                  cardBg: cardBg,
                  isDark: isDark,
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color cardBg,
    required Color fg,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: fg,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildJobHistoryItem({
    required String service,
    required String customer,
    required String location,
    required String time,
    required String payout,
    required Color fg,
    required Color cardBg,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service,
                  style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '$customer • $location',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            payout,
            style: const TextStyle(
              color: AppColors.success,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
