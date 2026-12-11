import 'package:flutter/material.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/instant_job_model.dart';
import 'package:workdo/models/kyc_model.dart';
import 'package:workdo/models/payment_transaction_model.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/digital_invoice_receipt_dialog.dart';

class AdminHqView extends StatelessWidget {
  const AdminHqView({super.key});

  @override
  Widget build(BuildContext context) {
    final syncService = WorkDoSyncService();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final cardBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return ValueListenableBuilder<AppRegion>(
      valueListenable: AppState.currentRegionNotifier,
      builder: (context, region, _) {
        return ListenableBuilder(
          listenable: syncService,
          builder: (context, _) {
        final ongoingInstantCount = syncService.activeInstantJob != null ? 1 : 0;
        final kycList = syncService.kycApplications;

        return Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.admin_panel_settings_rounded, color: AppColors.burntTerracotta),
                SizedBox(width: 8),
                Text(
                  'WorkDo HQ • Admin Control Panel',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ],
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Live Hyperlocal Zone Metrics
                Text(
                  'LIVE HYPERLOCAL ZONE METRICS (GWALIOR)',
                  style: const TextStyle(
                    color: AppColors.mutedTaupe,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Workers Online',
                        value: '${syncService.activeWorkersOnlineCount}',
                        icon: Icons.people_outline_rounded,
                        color: AppColors.statusOnlineSuccess,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Ongoing Instant Jobs',
                        value: '$ongoingInstantCount',
                        icon: Icons.flash_on_rounded,
                        color: AppColors.burntTerracotta,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Pending Trial Bookings',
                        value: '${syncService.pendingTrialBookingsCount}',
                        icon: Icons.calendar_today_rounded,
                        color: AppColors.mode2DailyText,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Total GMV',
                        value: AppState.formatCurrency(syncService.totalGmv),
                        icon: Icons.currency_rupee_rounded,
                        color: AppColors.deepEspresso,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // 2. REVENUE & MONETIZATION HQ (5 MULTI-STREAMS)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'REVENUE & MONETIZATION HQ (5 STREAMS)',
                      style: TextStyle(
                        color: AppColors.mutedTaupe,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('Live Revenue Engine', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Grand Net Profit Headline Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.deepEspresso,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Net Platform Profit',
                                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Zero-Subsidy Self-Sustaining Model',
                                style: TextStyle(color: AppColors.warmOchre, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.statusOnlineSuccess,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              '51.2% Net Margin',
                              style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            AppState.formatCurrency(syncService.totalWorkDoNetProfit),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'from ${AppState.formatCurrency(syncService.totalGmv)} GMV',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Segmented Proportional Visual Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 8,
                          child: Row(
                            children: [
                              Expanded(
                                flex: syncService.totalWorkerPassesRevenue,
                                child: Container(color: AppColors.warmOchre),
                              ),
                              Expanded(
                                flex: syncService.totalPlatformFeesRevenue,
                                child: Container(color: AppColors.burntTerracotta),
                              ),
                              Expanded(
                                flex: syncService.totalTrialPlacementsRevenue,
                                child: Container(color: AppColors.mode2DailyText),
                              ),
                              Expanded(
                                flex: syncService.totalProLeadCreditsRevenue,
                                child: Container(color: AppColors.mode3ProText),
                              ),
                              Expanded(
                                flex: syncService.totalMaterialAffiliatesRevenue,
                                child: Container(color: AppColors.statusOnlineSuccess),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Passes 28%', style: TextStyle(color: AppColors.warmOchre, fontSize: 10, fontWeight: FontWeight.w700)),
                          Text('Fees 13%', style: TextStyle(color: AppColors.burntTerracotta, fontSize: 10, fontWeight: FontWeight.w700)),
                          Text('Trials 12%', style: TextStyle(color: AppColors.mode2DailyText, fontSize: 10, fontWeight: FontWeight.w700)),
                          Text('Pro Leads 37%', style: TextStyle(color: AppColors.mode3ProText, fontSize: 10, fontWeight: FontWeight.w700)),
                          Text('Materials 10%', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 10, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 5 Streams Detailed Breakdown Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '5 DIVERSIFIED REVENUE STREAMS',
                        style: TextStyle(
                          color: fg,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),

                      _buildStreamRow(
                        icon: Icons.workspace_premium_rounded,
                        color: AppColors.warmOchre,
                        title: 'Stream 1: Worker 0% Daily Passes',
                        subtitle: '950 passes sold • ₹15/day unmetered order access',
                        amount: AppState.formatCurrency(syncService.totalWorkerPassesRevenue),
                        tag: '950 Passes',
                        fg: fg,
                      ),
                      const Divider(color: AppColors.borderWarm, height: 20),

                      _buildStreamRow(
                        icon: Icons.shield_rounded,
                        color: AppColors.burntTerracotta,
                        title: 'Stream 2: Safety & Platform Fees',
                        subtitle: '340 instant checkout transactions • ₹19 fixed fee',
                        amount: AppState.formatCurrency(syncService.totalPlatformFeesRevenue),
                        tag: '340 Jobs',
                        fg: fg,
                      ),
                      const Divider(color: AppColors.borderWarm, height: 20),

                      _buildStreamRow(
                        icon: Icons.handshake_rounded,
                        color: AppColors.mode2DailyText,
                        title: 'Stream 3: Staff 3-Day Trial Placements',
                        subtitle: '60 family trial placements • ₹99 WorkDo margin',
                        amount: AppState.formatCurrency(syncService.totalTrialPlacementsRevenue),
                        tag: '60 Staff',
                        fg: fg,
                      ),
                      const Divider(color: AppColors.borderWarm, height: 20),

                      _buildStreamRow(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.mode3ProText,
                        title: 'Stream 4: Pro Lead Credits & #1 Boosts',
                        subtitle: 'Architects, engineers & interior turnkey contractors',
                        amount: AppState.formatCurrency(syncService.totalProLeadCreditsRevenue),
                        tag: 'High ARPU',
                        fg: fg,
                      ),
                      const Divider(color: AppColors.borderWarm, height: 20),

                      _buildStreamRow(
                        icon: Icons.storefront_rounded,
                        color: AppColors.statusOnlineSuccess,
                        title: 'Stream 5: In-Job Material Store (10%)',
                        subtitle: '42 Lashkar & Morar hardware partner stores commission',
                        amount: AppState.formatCurrency(syncService.totalMaterialAffiliatesRevenue),
                        tag: '10% Affiliate',
                        fg: fg,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Real-Time Monetization Transaction Ledger
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'RECENT MONETIZATION TRANSACTIONS',
                            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                          const Text('Live Ledger', style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 10, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),

                      _buildTxLedgerItem(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.mode3ProText,
                        title: 'Pro Growth Pack (15 Lead Credits)',
                        party: 'Er. Rajesh Kushwah • Kushwah Infra',
                        time: '2 mins ago',
                        amount: '+${AppState.formatCurrency(1299)}',
                        fg: fg,
                      ),
                      _buildTxLedgerItem(
                        icon: Icons.storefront_rounded,
                        color: AppColors.statusOnlineSuccess,
                        title: 'Hardware Affiliate Commission (10%)',
                        party: 'CPVC Pipes & M-Seal • Order #MAT-901',
                        time: '8 mins ago',
                        amount: '+${AppState.formatCurrency(42)}',
                        fg: fg,
                      ),
                      _buildTxLedgerItem(
                        icon: Icons.shield_rounded,
                        color: AppColors.burntTerracotta,
                        title: 'Customer Safety & Platform Fee',
                        party: 'Aditya Sharma • Tap Leakage Repair',
                        time: '14 mins ago',
                        amount: '+${AppState.formatCurrency(19)}',
                        fg: fg,
                      ),
                      _buildTxLedgerItem(
                        icon: Icons.workspace_premium_rounded,
                        color: AppColors.warmOchre,
                        title: '0% Daily Worker Pass (24h)',
                        party: 'Dharmendra Yadav • Plumber Gwalior',
                        time: '22 mins ago',
                        amount: '+${AppState.formatCurrency(15)}',
                        fg: fg,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // 3. PAYMENTS, PAYOUTS & SETTLEMENTS LEDGER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'PAYMENTS & SETTLEMENTS LEDGER',
                      style: TextStyle(
                        color: AppColors.mutedTaupe,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.mode1InstantBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('UPI • Razorpay • Escrow', style: TextStyle(color: AppColors.burntTerracotta, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Top Settlement Summary Metrics
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Total Gateway Vol',
                        value: AppState.formatCurrency(syncService.paymentTransactions.fold<num>(0, (sum, tx) => sum + tx.totalAmount)),
                        icon: Icons.account_balance_wallet_rounded,
                        color: AppColors.statusOnlineSuccess,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Escrow Due (Hub)',
                        value: AppState.formatCurrency(syncService.paymentTransactions
                            .where((tx) => tx.settlementStatus == SettlementStatus.pendingEscrow)
                            .fold<num>(0, (sum, tx) => sum + tx.hardwareHubAmount)),
                        icon: Icons.hourglass_top_rounded,
                        color: AppColors.warmOchre,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Worker Labour Split',
                        value: AppState.formatCurrency(syncService.paymentTransactions.fold<num>(0, (sum, tx) => sum + tx.workerLabourAmount)),
                        icon: Icons.payments_rounded,
                        color: AppColors.mode2DailyText,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricTile(
                        title: 'Platform Fees Kept',
                        value: AppState.formatCurrency(syncService.paymentTransactions.fold<num>(0, (sum, tx) => sum + tx.platformFee)),
                        icon: Icons.shield_rounded,
                        color: AppColors.burntTerracotta,
                        cardBg: cardBg,
                        fg: fg,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Transactions List
                ...syncService.paymentTransactions.map((txn) {
                  final isPendingEscrow = txn.settlementStatus == SettlementStatus.pendingEscrow;
                  final isSettled = txn.settlementStatus == SettlementStatus.settled;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isPendingEscrow ? AppColors.warmOchre.withValues(alpha: 0.5) : AppColors.borderWarm,
                        width: isPendingEscrow ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Txn ID, Method & Status badges
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: AppColors.softSand,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(txn.paymentMethod.icon, color: AppColors.burntTerracotta, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      txn.id,
                                      style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 13),
                                    ),
                                    Text(
                                      'Inv: ${txn.invoiceNumber} • ${txn.createdAt.day}/${txn.createdAt.month} ${txn.createdAt.hour}:${txn.createdAt.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isSettled ? AppColors.successLight : AppColors.warningLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isSettled ? 'SETTLED ✅' : 'ESCROW HELD ⏳',
                                    style: TextStyle(
                                      color: isSettled ? AppColors.statusOnlineSuccess : AppColors.warmOchre,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Service and Customer
                        Text(
                          txn.serviceTitle,
                          style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${txn.customerName} • ${txn.gwaliorAddress}',
                          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Gateway Ref: ${txn.gatewayPaymentId} (${txn.paymentMethod.displayName.split('(').first.trim()})',
                          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10, fontStyle: FontStyle.italic),
                        ),

                        const SizedBox(height: 12),

                        // Split Billing Breakdown Pill Box
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF262320) : AppColors.warmAlabaster,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderWarm),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildSplitSubCol('Total Paid', AppState.formatCurrency(txn.totalAmount), AppColors.burntTerracotta, isBold: true),
                                  _buildSplitSubCol('Platform Fee', AppState.formatCurrency(txn.platformFee), fg),
                                  _buildSplitSubCol('Hardware Hub', AppState.formatCurrency(txn.hardwareHubAmount), isPendingEscrow ? AppColors.warmOchre : fg),
                                  _buildSplitSubCol('Worker Cash', AppState.formatCurrency(txn.workerLabourAmount), AppColors.statusOnlineSuccess),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Action Buttons: Instant Payout & Invoice Dialog
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  DigitalInvoiceReceiptDialog.show(context, transaction: txn);
                                },
                                icon: const Icon(Icons.receipt_long_rounded, size: 15),
                                label: const Text('Digital Invoice & QR'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: fg,
                                  side: const BorderSide(color: AppColors.borderWarm),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                            if (isPendingEscrow) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    syncService.settleHardwareHubPayout(txn.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Instant Payout of ${AppState.formatCurrency(txn.hardwareHubAmount)} dispatched to Gwalior Hardware Hub via IMPS/UPI! Settled ✅',
                                        ),
                                        backgroundColor: AppColors.statusOnlineSuccess,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.bolt_rounded, size: 16),
                                  label: const Text('Trigger Payout'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.statusOnlineSuccess,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 24),

                // 4. Worker KYC & Verification Queue
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'WORKER KYC & VERIFICATION QUEUE (${kycList.length})',
                      style: const TextStyle(
                        color: AppColors.mutedTaupe,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.mode1InstantBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('WorkDo Safe™ Protocol', style: TextStyle(color: AppColors.burntTerracotta, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                ...kycList.map((kyc) {
                  final isPending = kyc.status == KycStatus.pending;
                  final isApproved = kyc.status == KycStatus.approved;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.softSand,
                                  child: const Icon(Icons.person_rounded, color: AppColors.burntTerracotta, size: 22),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      kyc.workerName,
                                      style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 14),
                                    ),
                                    Text(
                                      '${kyc.trade} • ${kyc.experienceYears} Years Exp',
                                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isApproved
                                    ? AppColors.successLight
                                    : (isPending ? AppColors.warningLight : const Color(0xFFFEE2E2)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                kyc.status.name.toUpperCase(),
                                style: TextStyle(
                                  color: isApproved
                                      ? AppColors.statusOnlineSuccess
                                      : (isPending ? AppColors.statusWarningCounter : AppColors.statusErrorCancel),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.badge_rounded, size: 14, color: AppColors.mutedTaupe),
                            const SizedBox(width: 6),
                            Text(
                              'Aadhaar: ${kyc.aadhaarNumber}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.deepEspresso),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.location_on_rounded, size: 14, color: AppColors.mutedTaupe),
                            const SizedBox(width: 4),
                            Text(kyc.gwaliorArea, style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.softSand,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.volume_up_rounded, size: 16, color: AppColors.burntTerracotta),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '"${kyc.voiceIntroText}"',
                                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.mutedTaupe),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => syncService.rejectKyc(kyc.id),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.statusErrorCancel,
                                    side: const BorderSide(color: AppColors.statusErrorCancel),
                                  ),
                                  child: const Text('Reject KYC'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => syncService.approveKyc(kyc.id),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.statusOnlineSuccess,
                                  ),
                                  child: const Text('Approve & Verify'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 24),

                // 5. Live Order Monitor
                Text(
                  'LIVE ORDER MONITOR (ALL MODES)',
                  style: const TextStyle(
                    color: AppColors.mutedTaupe,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 12),

                // Active Instant Job if present
                if (syncService.activeInstantJob != null) ...[
                  _buildOrderMonitorRow(
                    mode: 'MODE 1 (INSTANT)',
                    title: AppState.getLocalizedServiceName(syncService.activeInstantJob!.serviceType),
                    customer: syncService.activeInstantJob!.customerName,
                    price: AppState.formatCurrency(syncService.activeInstantJob!.customerOfferPrice),
                    status: syncService.activeInstantJob!.status.label,
                    color: AppColors.burntTerracotta,
                    cardBg: cardBg,
                    fg: fg,
                  ),
                ],

                // Daily Trials
                ...syncService.bookedTrials.map((t) {
                  final rawRole = t['role'] as String;
                  final fee = t['trialFee'] as num;
                  return _buildOrderMonitorRow(
                    mode: 'MODE 2 (DAILY STAFF)',
                    title: '${AppState.getLocalizedServiceName(rawRole)} - 3-Day Trial',
                    customer: 'Aditya Sharma',
                    price: AppState.formatCurrency(fee),
                    status: t['status'] as String,
                    color: AppColors.mode2DailyText,
                    cardBg: cardBg,
                    fg: fg,
                  );
                }),

                // Pro Projects
                ...syncService.projectRFQs.map((rfq) {
                  return _buildOrderMonitorRow(
                    mode: 'MODE 3 (PRO RFQ)',
                    title: rfq.projectTitle,
                    customer: 'Aditya Sharma',
                    price: rfq.budgetRange,
                    status: rfq.status,
                    color: AppColors.mode3ProText,
                    cardBg: cardBg,
                    fg: fg,
                  );
                }),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
      },
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color cardBg,
    required Color fg,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildOrderMonitorRow({
    required String mode,
    required String title,
    required String customer,
    required String price,
    required String status,
    required Color color,
    required Color cardBg,
    required Color fg,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mode, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(title, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('$customer • $price', style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.softSand,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String amount,
    required String tag,
    required Color fg,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.softSand,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tag,
                      style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 9, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          amount,
          style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }

  Widget _buildTxLedgerItem({
    required IconData icon,
    required Color color,
    required String title,
    required String party,
    required String time,
    required String amount,
    required Color fg,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$party • $time',
                  style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              color: AppColors.statusOnlineSuccess,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitSubCol(String label, String value, Color color, {bool isBold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 9, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: isBold ? 13 : 11,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
