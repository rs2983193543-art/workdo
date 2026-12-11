import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/partner_pass_model.dart';
import 'package:workdo/models/payment_transaction_model.dart';
import 'package:workdo/services/payment_gateway_service.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';

class PartnerPassSubscriptionSheet extends StatefulWidget {
  const PartnerPassSubscriptionSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PartnerPassSubscriptionSheet(),
    );
  }

  @override
  State<PartnerPassSubscriptionSheet> createState() => _PartnerPassSubscriptionSheetState();
}

class _PartnerPassSubscriptionSheetState extends State<PartnerPassSubscriptionSheet> {
  final WorkDoSyncService _syncService = WorkDoSyncService();
  final PaymentGatewayService _gatewayService = PaymentGatewayService();

  PartnerPassType _selectedPass = PartnerPassType.daily;
  PaymentMethod _selectedPaymentMethod = PaymentMethod.upi;
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;

    final activePass = _syncService.activePartnerPass;
    final isDaily = _selectedPass == PartnerPassType.daily;
    final price = isDaily ? 19 : 299;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.warmOchre,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '0% Commission Pass Wallet',
                        style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      const Text(
                        'WorkDo Partner Zero-Commission Engine',
                        style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Active Pass Status Badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: activePass.isExpired ? const Color(0xFFFEE2E2) : AppColors.successLight,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: activePass.isExpired ? AppColors.statusErrorCancel : AppColors.statusOnlineSuccess,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          activePass.isExpired ? Icons.timer_off_rounded : Icons.timer_rounded,
                          color: activePass.isExpired ? AppColors.statusErrorCancel : AppColors.statusOnlineSuccess,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    activePass.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: activePass.isExpired ? AppColors.statusErrorCancel : AppColors.statusOnlineSuccess,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      activePass.isExpired ? 'EXPIRED' : 'ACTIVE',
                                      style: TextStyle(
                                        color: activePass.isExpired ? AppColors.statusErrorCancel : AppColors.statusOnlineSuccess,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activePass.isExpired
                                    ? 'Pass khatam ho gaya hai. Agle orders pane ke liye renew karein.'
                                    : 'Validity: ${activePass.formattedRemaining} • 0% Commission Active',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: activePass.isExpired ? AppColors.statusErrorCancel : AppColors.deepEspresso,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'CHOOSE PASS PLAN',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mutedTaupe,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Option A: Daily Pass (₹19 / Day)
                  _buildPassOption(
                    type: PartnerPassType.daily,
                    title: 'Daily Pass',
                    price: '₹19 / Day',
                    duration: 'Valid for 24 Hours',
                    description: 'Unlimited instant bookings in Gwalior 5km zone. 0% Commission on every single order.',
                    badge: 'FLEXIBLE',
                    badgeColor: AppColors.burntTerracotta,
                    isSelected: _selectedPass == PartnerPassType.daily,
                    fg: fg,
                  ),

                  const SizedBox(height: 10),

                  // Option B: Monthly Super Pass (₹299 / Month)
                  _buildPassOption(
                    type: PartnerPassType.monthly,
                    title: 'Monthly Super Pass',
                    price: '₹299 / Month',
                    duration: 'Valid for 30 Days (720 hrs)',
                    description: 'Save 48% vs daily passes. Includes Priority Radar Alerts & Top Placement on Customer Home Map.',
                    badge: 'SAVE 48% + PRIORITY RADAR',
                    badgeColor: AppColors.statusOnlineSuccess,
                    isSelected: _selectedPass == PartnerPassType.monthly,
                    fg: fg,
                  ),

                  const SizedBox(height: 16),
                  Text(
                    'PAYMENT METHOD',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mutedTaupe,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Method 1: Instant UPI AutoPay
                  _buildPaymentRadio(
                    method: PaymentMethod.upi,
                    title: 'UPI (Google Pay / PhonePe / Paytm)',
                    subtitle: 'Direct 1-tap checkout via UPI app',
                    icon: Icons.qr_code_2_rounded,
                    fg: fg,
                  ),
                  const SizedBox(height: 8),

                  // Method 2: Razorpay Subscription
                  _buildPaymentRadio(
                    method: PaymentMethod.razorpay,
                    title: 'Razorpay AutoPay / Cards / NetBanking',
                    subtitle: 'Automated renewal with instant invoice',
                    icon: Icons.credit_card_rounded,
                    fg: fg,
                  ),

                  const SizedBox(height: 16),

                  // Pass Transaction History
                  Text(
                    'PASS SUBSCRIPTION HISTORY',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mutedTaupe,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),

                  ..._syncService.partnerPassHistory.map((hist) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(hist.title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg)),
                              Text('${hist.paymentMethod} • ${hist.paymentTxnId}', style: const TextStyle(fontSize: 9, color: AppColors.mutedTaupe)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(AppState.formatCurrency(hist.priceInr), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.burntTerracotta)),
                              Text(hist.isActive ? 'Active' : 'Expired', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: hist.isActive ? AppColors.statusOnlineSuccess : AppColors.mutedTaupe)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Main Buy & Test Buttons
          Column(
            children: [
              CustomButton(
                text: _isProcessing ? 'Activating Pass...' : 'Activate Pass • ${AppState.formatCurrency(price)}',
                icon: Icons.check_circle_rounded,
                isLoading: _isProcessing,
                onPressed: _isProcessing ? null : () => _executePassPurchase(),
              ),
              const SizedBox(height: 8),

              // Instant Test Mode Pass Button
              InkWell(
                onTap: _isProcessing ? null : () => _executePassPurchase(isSimulation: true),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.softSand,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt_rounded, size: 14, color: AppColors.warmOchre),
                      SizedBox(width: 4),
                      Text(
                        'Instant Pass Activation (Simulator Test Mode)',
                        style: TextStyle(color: AppColors.deepEspresso, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPassOption({
    required PartnerPassType type,
    required String title,
    required String price,
    required String duration,
    required String description,
    required String badge,
    required Color badgeColor,
    required bool isSelected,
    required Color fg,
  }) {
    return InkWell(
      onTap: () => setState(() => _selectedPass = type),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.mode1InstantBg : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.burntTerracotta : AppColors.borderWarm,
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: fg)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(color: badgeColor, fontSize: 9, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                Text(
                  price,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.burntTerracotta),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(duration, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedTaupe)),
            const SizedBox(height: 6),
            Text(description, style: TextStyle(fontSize: 11, color: fg, height: 1.3)),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentRadio({
    required PaymentMethod method,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color fg,
  }) {
    final isSelected = _selectedPaymentMethod == method;

    return InkWell(
      onTap: () => setState(() => _selectedPaymentMethod = method),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.softSand : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? AppColors.burntTerracotta : AppColors.borderWarm),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isSelected ? AppColors.burntTerracotta : AppColors.mutedTaupe),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg)),
                  Text(subtitle, style: const TextStyle(fontSize: 9, color: AppColors.mutedTaupe)),
                ],
              ),
            ),
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.burntTerracotta : AppColors.mutedTaupe.withValues(alpha: 0.5),
                  width: isSelected ? 5.5 : 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _executePassPurchase({bool isSimulation = false}) async {
    setState(() => _isProcessing = true);

    try {
      if (!isSimulation && _selectedPaymentMethod == PaymentMethod.upi) {
        final upiUrl = _gatewayService.generateUpiPaymentUrl(
          amount: _selectedPass == PartnerPassType.daily ? 19 : 299,
          transactionNote: 'WorkDo Partner Pass',
          transactionRef: 'PASS-${DateTime.now().millisecondsSinceEpoch}',
        );
        await _gatewayService.launchUpiIntent(upiUrl);
      }

      await Future.delayed(const Duration(milliseconds: 600));

      _syncService.purchasePartnerPass(_selectedPass, _selectedPaymentMethod);

      if (!mounted) return;
      setState(() => _isProcessing = false);

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_selectedPass == PartnerPassType.daily ? "Daily Pass" : "Monthly Super Pass"} successfully activated! Unlimited orders ready.',
          ),
          backgroundColor: AppColors.statusOnlineSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment error: $e'), backgroundColor: AppColors.statusErrorCancel),
        );
      }
    }
  }
}
