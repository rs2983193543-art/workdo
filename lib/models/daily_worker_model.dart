class DailyWorkerModel {
  final String id;
  final String name;
  final String phone;
  final String role; // 'Home Cook', 'Daily Maid', 'Babysitter', 'Elderly Care'
  final String experience;
  final double rating;
  final int reviewsCount;
  final int monthlySalary;
  final String shiftTiming; // 'Morning (7am-11am)', 'Evening (4pm-8pm)', 'Full Day (8am-6pm)'
  final String householdSizeFit; // '1-2 Members', '3-4 Members', '5+ Members'
  final List<String> specialities; // e.g. ['North Indian', 'Marwadi', 'Diet Food'] or ['Cleaning', 'Utensils']
  final bool isAadhaarVerified;
  final bool isPoliceVerified;
  final bool freeReplacementGuarantee;
  final List<String> languages;
  final double distanceKm;
  final String locationArea;
  final String bio;

  const DailyWorkerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.experience,
    required this.rating,
    required this.reviewsCount,
    required this.monthlySalary,
    required this.shiftTiming,
    required this.householdSizeFit,
    required this.specialities,
    this.isAadhaarVerified = true,
    this.isPoliceVerified = true,
    this.freeReplacementGuarantee = true,
    required this.languages,
    required this.distanceKm,
    required this.locationArea,
    required this.bio,
  });
}
