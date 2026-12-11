import 'package:flutter/material.dart';

class MaterialStoreItem {
  final String id;
  final String name;
  final String category; // 'Plumbing', 'Electrical', 'Hardware', 'Paints'
  final int priceInr;
  final String unit;
  final IconData icon;
  final String brand;
  final String partnerStoreName;

  const MaterialStoreItem({
    required this.id,
    required this.name,
    required this.category,
    required this.priceInr,
    required this.unit,
    required this.icon,
    required this.brand,
    required this.partnerStoreName,
  });
}

class MaterialOrderModel {
  final String id;
  final String jobId;
  final String itemName;
  final String brand;
  final int quantity;
  final int unitPriceInr;
  final int totalCostInr;
  final double affiliateCommissionRate; // 10% (0.10)
  final int affiliateCommissionInr;
  final String partnerStoreName;
  final String requestedByRole; // 'Partner (Rameshwar Sharma)'
  final String status; // 'Dispatched (10 min delivery)', 'Delivered to Site', 'Added to Bill'
  final DateTime orderedAt;

  MaterialOrderModel({
    required this.id,
    required this.jobId,
    required this.itemName,
    required this.brand,
    required this.quantity,
    required this.unitPriceInr,
    required this.totalCostInr,
    this.affiliateCommissionRate = 0.10,
    required this.affiliateCommissionInr,
    required this.partnerStoreName,
    required this.requestedByRole,
    this.status = 'Dispatched (10 min delivery)',
    required this.orderedAt,
  });
}
