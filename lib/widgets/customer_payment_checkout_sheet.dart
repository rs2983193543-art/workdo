import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/payment_transaction_model.dart';
import 'package:workdo/services/payment_gateway_service.dart';
import 'package:workdo/services/workdo_sync_service.dart';
import 'package:workdo/widgets/custom_button.dart';
import 'package:workdo/widgets/digital_invoice_receipt_dialog.dart';

class CustomerPaymentCheckoutSheet extends StatefulWidget {
  final String orderId;
  final String serviceTitle;
  final String customerName;
  final num hardwareHubAmount;
  final num platformFee;
  final num workerLabourAmount;
  final VoidCallback onPaymentComplete;

  const CustomerPaymentCheckoutSheet({
    super.key,
    required this.orderId,
    required this.serviceTitle,
    required this.customerName,
    this.hardwareHubAmount = 0,
    required this.platformFee,
    required this.workerLabourAmount,
    required this.onPaymentComplete,
  });

  static void show(
    BuildContext context, {
    required String orderId,
    required String serviceTitle,
    required String customerName,
    num hardwareHubAmount = 0,
    required num platformFee,
    required num workerLabourAmount,
    required VoidCallback onPaymentComplete,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CustomerPaymentCheckoutSheet(
        orderId: orderId,
        serviceTitle: serviceTitle,
        customerName: customerName,
        hardwareHubAmount: hardwareHubAmount,
        platformFee: platformFee,
        workerLabourAmount: workerLabourAmount,
        onPaymentComplete: onPaymentComplete,
      ),
    );
  }

  @override
  State<CustomerPaymentCheckoutSheet> createState() => _CustomerPaymentCheckoutSheetState();
}

class _CustomerPaymentCheckoutSheetState extends State<CustomerPaymentCheckoutSheet> {
  final PaymentGatewayService _gatewayService = PaymentGatewayService();
  final WorkDoSyncService _syncService = WorkDoSyncService();

  PaymentMethod _selectedMethod = PaymentMethod.upi;
  bool _isProcessing = false;
  bool _showUpiQr = true;

  num get _prepaidAmount => widget.hardwareHubAmount + widget.platformFee;
  num get _totalOrderAmount => _prepaidAmount + widget.workerLabourAmount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final region = AppState.currentRegion;
    final isGlobal = region != AppRegion.india;

    final upiUrl = _gatewayService.generateUpiPaymentUrl(
      amount: _prepaidAmount > 0 ? _prepaidAmount : _totalOrderAmount,
      transactionNote: 'WorkDo Order ${widget.orderId}',
      transactionRef: widget.orderId,
    );

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),

          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Secure Checkout & Split Billing',
                    style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Transparent UPI & Gateway Escrow for Gwalior',
                    style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.mode1InstantBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_rounded, size: 12, color: AppColors.burntTerracotta),
                    SizedBox(width: 4),
                    Text(
                      '256-Bit SSL',
                      style: TextStyle(color: AppColors.burntTerracotta, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Flexible Content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Transparent Split Payment Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.softSand,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderWarm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'ITEMIZED SPLIT BREAKDOWN',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.mutedTaupe,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              'Order: #${widget.orderId}',
                              style: const TextStyle(fontSize: 10, color: AppColors.mutedTaupe, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Line 1: Hardware Hub Material
                        if (widget.hardwareHubAmount > 0) ...[
                          _buildSplitLine(
                            icon: Icons.storefront_rounded,
                            title: 'Hardware Hub Material (Prepaid)',
                            subtitle: 'Sent directly to local partner hardware store in Lashkar',
                            amount: AppState.formatCurrency(widget.hardwareHubAmount),
                            fg: fg,
                          ),
                          const SizedBox(height: 8),
                        ],

                        // Line 2: WorkDo Safety Fee
                        _buildSplitLine(
                          icon: Icons.shield_rounded,
                          title: 'WorkDo Safety & Platform Protocol (Prepaid)',
                          subtitle: 'Verified partner insurance, background check & GST',
                          amount: AppState.formatCurrency(widget.platformFee),
                          fg: fg,
                        ),

                        // Line 3: Direct Worker Charge
                        if (widget.workerLabourAmount > 0) ...[
                          const SizedBox(height: 8),
                          _buildSplitLine(
                            icon: Icons.handshake_rounded,
                            title: 'Worker Labour Charge (Pay On-Site)',
                            subtitle: 'Pay direct to partner via Cash or personal UPI upon completion',
                            amount: AppState.formatCurrency(widget.workerLabourAmount),
                            fg: fg,
                            isLabour: true,
                          ),
                        ],

                        const SizedBox(height: 10),
                        Divider(color: AppColors.borderWarm),
                        const SizedBox(height: 6),

                        // Amount Payable Online Right Now
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Prepaid Amount (Payable Now):',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.deepEspresso),
                                ),
                                if (widget.workerLabourAmount > 0)
                                  Text(
                                    '+ ${AppState.formatCurrency(widget.workerLabourAmount)} after job direct to worker',
                                    style: const TextStyle(fontSize: 10, color: AppColors.mode2DailyText, fontWeight: FontWeight.w700),
                                  ),
                              ],
                            ),
                            Text(
                              AppState.formatCurrency(_prepaidAmount > 0 ? _prepaidAmount : _totalOrderAmount),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppColors.burntTerracotta,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Select Payment Gateway Method
                  Text(
                    'CHOOSE PAYMENT METHOD',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.mutedTaupe,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Method 1: Instant UPI (Default for India)
                  if (!isGlobal) ...[
                    _buildMethodRadio(
                      method: PaymentMethod.upi,
                      title: 'Instant UPI App & QR Pay',
                      subtitle: 'Google Pay, PhonePe, Paytm, CRED or Any UPI App',
                      badge: 'Zero Convenience Fee',
                      icon: Icons.qr_code_2_rounded,
                      fg: fg,
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Method 2: Razorpay Gateway
                  _buildMethodRadio(
                    method: PaymentMethod.razorpay,
                    title: 'Razorpay Gateway',
                    subtitle: 'Debit/Credit Cards, NetBanking, Simpl & Wallets',
                    badge: 'Instant Receipt',
                    icon: Icons.credit_card_rounded,
                    fg: fg,
                  ),
                  const SizedBox(height: 8),

                  // Method 3: Stripe Global Checkout
                    if (isGlobal) ...[
                      _buildMethodRadio(
                        method: PaymentMethod.stripe,
                        title: 'Stripe International Checkout',
                        subtitle: 'Visa, Mastercard, Amex, Apple Pay (${AppState.currentRegionConfig.currencyCode})',
                        badge: 'Global Currency',
                        icon: Icons.language_rounded,
                        fg: fg,
                      ),
                    const SizedBox(height: 8),
                  ],

                  // Method 4: Cash Direct to Worker
                  if (widget.hardwareHubAmount == 0) ...[
                    _buildMethodRadio(
                      method: PaymentMethod.cashDirectToWorker,
                      title: 'Direct Cash / UPI to Worker on Arrival',
                      subtitle: 'Pay platform fee and labour fee together at your doorstep',
                      badge: 'Pay Later',
                      icon: Icons.payments_rounded,
                      fg: fg,
                    ),
                  ],

                  const SizedBox(height: 14),

                  // 3. Dynamic UPI QR Box (when UPI selected)
                  if (_selectedMethod == PaymentMethod.upi && !isGlobal) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.pureWarmWhite,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.burntTerracotta.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.qr_code_scanner_rounded, size: 16, color: AppColors.burntTerracotta),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Scan Dynamic UPI QR to Pay',
                                    style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () => setState(() => _showUpiQr = !_showUpiQr),
                                style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                                child: Text(_showUpiQr ? 'Hide QR' : 'Show QR'),
                              ),
                            ],
                          ),

                          if (_showUpiQr) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.borderWarm),
                                ),
                                child: QrImageView(
                                  data: upiUrl,
                                  version: QrVersions.auto,
                                  size: 140,
                                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.deepEspresso),
                                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.deepEspresso),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Amount: ${AppState.formatCurrency(_prepaidAmount > 0 ? _prepaidAmount : _totalOrderAmount)} • VPA: ${PaymentGatewayService.officialUpiVpa}',
                              style: const TextStyle(fontSize: 10, color: AppColors.mutedTaupe, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),

                            // Quick Deep Link UPI Intent Buttons
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _handleUpiAppLaunch(upiUrl),
                                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                                    label: const Text('Pay via Any UPI App'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.burntTerracotta,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(const ClipboardData(text: PaymentGatewayService.officialUpiVpa));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('UPI ID (workdo@upi) copied to clipboard!'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 14),
                                  label: const Text('Copy ID'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.deepEspresso,
                                    side: const BorderSide(color: AppColors.borderWarm),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Main Action & Test Simulator
          Column(
            children: [
              CustomButton(
                text: _isProcessing
                    ? 'Processing Payment...'
                    : 'Pay Now ${AppState.formatCurrency(_prepaidAmount > 0 ? _prepaidAmount : _totalOrderAmount)}',
                icon: Icons.lock_outline_rounded,
                isLoading: _isProcessing,
                onPressed: _isProcessing ? null : () => _executePaymentProcess(),
              ),
              const SizedBox(height: 8),

              // "Simulate Successful Payment (Test Mode)" Fallback Button
              InkWell(
                onTap: _isProcessing ? null : () => _executePaymentProcess(isSimulation: true),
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
                        'Simulate Successful Payment (Instant Test Mode)',
                        style: TextStyle(
                          color: AppColors.deepEspresso,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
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

  Widget _buildSplitLine({
    required IconData icon,
    required String title,
    required String subtitle,
    required String amount,
    required Color fg,
    bool isLabour = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: isLabour ? AppColors.mode2DailyText : AppColors.burntTerracotta),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isLabour ? AppColors.mode2DailyText : fg,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: AppColors.mutedTaupe),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: isLabour ? AppColors.mode2DailyText : fg,
          ),
        ),
      ],
    );
  }

  Widget _buildMethodRadio({
    required PaymentMethod method,
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required Color fg,
  }) {
    final isSelected = _selectedMethod == method;

    return InkWell(
      onTap: () => setState(() => _selectedMethod = method),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.mode1InstantBg : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.burntTerracotta : AppColors.borderWarm,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.burntTerracotta : AppColors.mutedTaupe, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(badge, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.statusOnlineSuccess)),
                      ),
                    ],
                  ),
                  Text(subtitle, style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 10)),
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

  Future<void> _handleUpiAppLaunch(String upiUrl) async {
    final launched = await _gatewayService.launchUpiIntent(upiUrl);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('UPI App not found on this device. Please scan the QR code above or use Test Mode.'),
          backgroundColor: AppColors.burntTerracotta,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _executePaymentProcess({bool isSimulation = false}) async {
    setState(() => _isProcessing = true);

    try {
      final txn = _gatewayService.simulatePaymentSuccess(
        orderId: widget.orderId,
        customerName: widget.customerName,
        serviceTitle: widget.serviceTitle,
        totalAmount: _totalOrderAmount,
        hardwareHubAmount: widget.hardwareHubAmount,
        platformFee: widget.platformFee,
        workerLabourAmount: widget.workerLabourAmount,
        paymentMethod: _selectedMethod,
      );

      // Record transaction into WorkDo ledger
      _syncService.recordPaymentTransaction(txn);

      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      setState(() => _isProcessing = false);

      Navigator.pop(context); // Close checkout bottom sheet

      // Trigger caller callback
      widget.onPaymentComplete();

      // Immediately show Digital GST & Udyam Tax Invoice
      DigitalInvoiceReceiptDialog.show(context, transaction: txn);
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
