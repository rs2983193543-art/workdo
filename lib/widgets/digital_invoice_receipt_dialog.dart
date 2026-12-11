import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/models/payment_transaction_model.dart';

class DigitalInvoiceReceiptDialog extends StatelessWidget {
  final PaymentTransactionModel transaction;

  const DigitalInvoiceReceiptDialog({
    super.key,
    required this.transaction,
  });

  static void show(BuildContext context, {required PaymentTransactionModel transaction}) {
    showDialog(
      context: context,
      builder: (context) => DigitalInvoiceReceiptDialog(transaction: transaction),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
          maxWidth: 440,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Invoice Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.deepEspresso,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.burntTerracotta,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WorkDo Technologies Pvt Ltd',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                        ),
                        Text(
                          'GST Tax & Udyam Digital Invoice',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),

            // Scrollable Invoice Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Invoice Meta Block
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'INVOICE NO:',
                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.mutedTaupe),
                            ),
                            Text(
                              transaction.invoiceNumber,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: fg),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Date: ${transaction.createdAt.day}/${transaction.createdAt.month}/${transaction.createdAt.year} ${transaction.createdAt.hour}:${transaction.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 10, color: AppColors.mutedTaupe),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'PAID & VERIFIED',
                                style: TextStyle(color: AppColors.statusOnlineSuccess, fontSize: 9, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SAC: ${transaction.hsnSacCode}',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedTaupe),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(color: AppColors.borderWarm),
                    const SizedBox(height: 8),

                    // Compliance Badges (GSTIN & Udyam)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderWarm),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('GSTIN (Madhya Pradesh):', style: TextStyle(fontSize: 10, color: AppColors.mutedTaupe, fontWeight: FontWeight.w600)),
                              Text(transaction.gstin, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.deepEspresso)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Udyam Reg No:', style: TextStyle(fontSize: 10, color: AppColors.mutedTaupe, fontWeight: FontWeight.w600)),
                              Text(transaction.udyamRegNo, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.deepEspresso)),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Customer & Site Address
                    Text(
                      'BILLED TO:',
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.mutedTaupe),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      transaction.customerName,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: fg),
                    ),
                    Text(
                      '${transaction.customerPhone} • ${transaction.gwaliorAddress}',
                      style: const TextStyle(fontSize: 11, color: AppColors.mutedTaupe),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      'ITEMIZED SPLIT BREAKDOWN:',
                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.mutedTaupe, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 8),

                    // Breakdown Rows
                    _buildInvoiceItemRow(
                      title: 'WorkDo Platform & Safety Protocol',
                      subtitle: 'Hyperlocal matching, insurance & customer guarantee',
                      amount: AppState.formatCurrency(transaction.platformFee),
                      fg: fg,
                    ),

                    if (transaction.hardwareHubAmount > 0) ...[
                      const SizedBox(height: 8),
                      _buildInvoiceItemRow(
                        title: 'Hardware Hub Materials (Prepaid)',
                        subtitle: 'Genuine Astral/Havells parts dispatched from Lashkar Hub',
                        amount: AppState.formatCurrency(transaction.hardwareHubAmount),
                        fg: fg,
                      ),
                    ],

                    if (transaction.workerLabourAmount > 0) ...[
                      const SizedBox(height: 8),
                      _buildInvoiceItemRow(
                        title: 'Partner On-Site Labour (Direct)',
                        subtitle: 'Pay directly to technician upon satisfactory job completion',
                        amount: AppState.formatCurrency(transaction.workerLabourAmount),
                        fg: fg,
                        isLabour: true,
                      ),
                    ],

                    const SizedBox(height: 10),
                    Divider(color: AppColors.borderWarm),
                    const SizedBox(height: 6),

                    // GST Details
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('CGST (9.0% on platform fee):', style: TextStyle(fontSize: 10, color: AppColors.mutedTaupe)),
                        Text(AppState.formatCurrency(transaction.cgstAmount), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('SGST (9.0% on platform fee):', style: TextStyle(fontSize: 10, color: AppColors.mutedTaupe)),
                        Text(AppState.formatCurrency(transaction.sgstAmount), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
                      ],
                    ),

                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.softSand,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Order Value:',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.deepEspresso),
                          ),
                          Text(
                            AppState.formatCurrency(transaction.totalAmount),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppColors.burntTerracotta),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Verification QR & Gateway Reference
                    Row(
                      children: [
                        SizedBox(
                          width: 60,
                          height: 60,
                          child: QrImageView(
                            data: 'https://workdo.in/verify-invoice?num=${transaction.invoiceNumber}&ref=${transaction.gatewayPaymentId}',
                            version: QrVersions.auto,
                            size: 60,
                            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.deepEspresso),
                            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.deepEspresso),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Payment Method: ${transaction.paymentMethod.displayName}',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
                              ),
                              Text(
                                'Gateway Ref: ${transaction.gatewayPaymentId}',
                                style: const TextStyle(fontSize: 10, color: AppColors.mutedTaupe),
                              ),
                              const Text(
                                'Scan QR to authenticate digital tax stamp',
                                style: TextStyle(fontSize: 9, color: AppColors.statusOnlineSuccess, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Action Buttons
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bg,
                border: Border(top: BorderSide(color: AppColors.borderWarm)),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Invoice ${transaction.invoiceNumber} shared to WhatsApp +91 98260 55443!'),
                            backgroundColor: AppColors.statusOnlineSuccess,
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: const Text('Share WhatsApp'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.deepEspresso,
                        side: const BorderSide(color: AppColors.borderWarm),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('GST Invoice ${transaction.invoiceNumber} PDF downloaded successfully!'),
                            backgroundColor: AppColors.statusOnlineSuccess,
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text('Download PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.burntTerracotta,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceItemRow({
    required String title,
    required String subtitle,
    required String amount,
    required Color fg,
    bool isLabour = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                style: const TextStyle(fontSize: 9, color: AppColors.mutedTaupe),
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
}
