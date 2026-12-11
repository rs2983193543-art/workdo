class LeadCreditPack {
  final String id;
  final String title;
  final int leadCredits;
  final int priceInr;
  final String description;
  final bool isPopular;
  final String? bonusBadge;

  const LeadCreditPack({
    required this.id,
    required this.title,
    required this.leadCredits,
    required this.priceInr,
    required this.description,
    this.isPopular = false,
    this.bonusBadge,
  });
}
