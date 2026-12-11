import 'package:flutter_test/flutter_test.dart';
import 'package:workdo/models/partner_pass_model.dart';
import 'package:workdo/models/payment_transaction_model.dart';
import 'package:workdo/services/payment_gateway_service.dart';
import 'package:workdo/services/workdo_sync_service.dart';

void main() {
  group('PaymentGatewayService & Split Billing Tests', () {
    final gateway = PaymentGatewayService();

    test('generateUpiPaymentUrl generates compliant NPCI UPI deep-link', () {
      final url = gateway.generateUpiPaymentUrl(
        amount: 244,
        transactionNote: 'WorkDo Order ORD-101',
        transactionRef: 'ORD-101',
      );

      expect(url.startsWith('upi://pay?'), isTrue);
      expect(url.contains('pa=workdo@upi'), isTrue);
      expect(url.contains('pn=WorkDo%20Technologies%20Pvt%20Ltd'), isTrue);
      expect(url.contains('am=244.00'), isTrue);
      expect(url.contains('cu=INR'), isTrue);
    });

    test('WorkDoSyncService records payment transaction and settles escrow payout', () {
      final syncService = WorkDoSyncService();
      final initialTxnCount = syncService.paymentTransactions.length;

      final txn = PaymentTransactionModel(
        id: 'TXN-TEST-999',
        orderId: 'TEST-ORD-999',
        customerName: 'Test Customer',
        customerPhone: '+91 99999 88888',
        serviceTitle: 'Plumbing - Kitchen Sink Trap',
        gwaliorAddress: 'City Center, Gwalior',
        totalAmount: 394,
        hardwareHubAmount: 225,
        platformFee: 19,
        workerLabourAmount: 150,
        paymentMethod: PaymentMethod.upi,
        gatewayPaymentId: 'test_pay_9999',
        invoiceNumber: 'INV-WD-2026-9999',
        cgstAmount: 1.71,
        sgstAmount: 1.71,
        createdAt: DateTime.now(),
        settlementStatus: SettlementStatus.pendingEscrow,
      );

      syncService.recordPaymentTransaction(txn);

      expect(syncService.paymentTransactions.length, initialTxnCount + 1);
      expect(txn.orderId, 'TEST-ORD-999');
      expect(txn.totalAmount, 394);
      expect(txn.hardwareHubAmount, 225);
      expect(txn.settlementStatus, SettlementStatus.pendingEscrow);

      // Settle the Escrow payout
      syncService.settleHardwareHubPayout(txn.id);

      final updatedTxn = syncService.paymentTransactions.firstWhere((t) => t.id == txn.id);
      expect(updatedTxn.settlementStatus, SettlementStatus.settled);
    });

    test('WorkDoSyncService activates 0% Partner Pass subscription', () {
      final syncService = WorkDoSyncService();

      syncService.purchasePartnerPass(
        PartnerPassType.monthly,
        PaymentMethod.razorpay,
      );

      final pass = syncService.activePartnerPass;
      expect(pass, isNotNull);
      expect(pass.type, PartnerPassType.monthly);
      expect(pass.priceInr, 299);
      expect(pass.isActive, isTrue);
      expect(pass.isExpired, isFalse);
      expect(syncService.partnerPassHistory.isNotEmpty, isTrue);
      expect(pass.formattedRemaining.isNotEmpty, isTrue);
    });
  });
}
