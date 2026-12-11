import 'package:flutter/material.dart';

enum PaymentMethod {
  upi,
  razorpay,
  stripe,
  cashDirectToWorker,
}

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.upi:
        return 'Instant UPI (GPay/PhonePe/Paytm)';
      case PaymentMethod.razorpay:
        return 'Razorpay Gateway (Cards/NetBanking)';
      case PaymentMethod.stripe:
        return 'Stripe Global Checkout (USD/AED/GBP)';
      case PaymentMethod.cashDirectToWorker:
        return 'Direct Cash / UPI to Worker';
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentMethod.upi:
        return Icons.qr_code_2_rounded;
      case PaymentMethod.razorpay:
        return Icons.credit_card_rounded;
      case PaymentMethod.stripe:
        return Icons.language_rounded;
      case PaymentMethod.cashDirectToWorker:
        return Icons.payments_rounded;
    }
  }
}

enum PaymentStatus {
  success,
  pending,
  failed,
  refunded,
}

enum SettlementStatus {
  settled,
  pendingEscrow,
  processing,
}

class PaymentTransactionModel {
  final String id;
  final String orderId;
  final String customerName;
  final String customerPhone;
  final String serviceTitle;
  final String gwaliorAddress;
  final num totalAmount;
  final num hardwareHubAmount;
  final num platformFee;
  final num workerLabourAmount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  SettlementStatus settlementStatus;
  final String gatewayPaymentId;
  final String invoiceNumber;
  final String gstin;
  final String udyamRegNo;
  final String hsnSacCode;
  final double cgstRate;
  final double sgstRate;
  final num cgstAmount;
  final num sgstAmount;
  final DateTime createdAt;

  PaymentTransactionModel({
    required this.id,
    required this.orderId,
    required this.customerName,
    this.customerPhone = '+91 98260 55443',
    required this.serviceTitle,
    this.gwaliorAddress = 'MITS Campus, Thatipur, Gwalior, MP',
    required this.totalAmount,
    this.hardwareHubAmount = 0,
    required this.platformFee,
    required this.workerLabourAmount,
    required this.paymentMethod,
    this.paymentStatus = PaymentStatus.success,
    this.settlementStatus = SettlementStatus.settled,
    required this.gatewayPaymentId,
    required this.invoiceNumber,
    this.gstin = '23AABCW1928K1Z5',
    this.udyamRegNo = 'UDYAM-MP-20-0094821',
    this.hsnSacCode = '998713',
    this.cgstRate = 0.09,
    this.sgstRate = 0.09,
    required this.cgstAmount,
    required this.sgstAmount,
    required this.createdAt,
  });

  num get prepaidTotal => hardwareHubAmount + platformFee;
  num get directToWorkerTotal => workerLabourAmount;
}
