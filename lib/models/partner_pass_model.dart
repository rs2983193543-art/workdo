enum PartnerPassType {
  daily,
  monthly,
}

class PartnerPassSubscription {
  final String id;
  final PartnerPassType type;
  final String title;
  final int priceInr;
  final int validityHours;
  final DateTime activatedAt;
  final DateTime expiresAt;
  final String paymentMethod;
  final String paymentTxnId;
  final bool isActive;
  final String benefitHighlight;

  PartnerPassSubscription({
    required this.id,
    required this.type,
    required this.title,
    required this.priceInr,
    required this.validityHours,
    required this.activatedAt,
    required this.expiresAt,
    required this.paymentMethod,
    required this.paymentTxnId,
    this.isActive = true,
    required this.benefitHighlight,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Duration get remainingDuration {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  String get formattedRemaining {
    final rem = remainingDuration;
    if (rem == Duration.zero) return 'Expired';
    if (rem.inDays > 0) {
      return '${rem.inDays}d ${rem.inHours % 24}h remaining';
    }
    return '${rem.inHours}h ${rem.inMinutes % 60}m remaining';
  }
}
