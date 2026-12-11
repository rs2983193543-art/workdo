class WorkerModel {
  final String id;
  final String name;
  final String phone;
  final String trade;
  final int experienceYears;
  final String gwaliorArea;
  final bool isVerified;
  final bool isOnline;
  final double rating;
  final int completedJobs;
  final double? latitude;
  final double? longitude;
  final String? vehicleNumber;
  final String? aadhaarNumber;

  const WorkerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.trade,
    required this.experienceYears,
    required this.gwaliorArea,
    this.isVerified = true,
    this.isOnline = true,
    this.rating = 4.9,
    this.completedJobs = 520,
    this.latitude,
    this.longitude,
    this.vehicleNumber,
    this.aadhaarNumber,
  });

  WorkerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? trade,
    int? experienceYears,
    String? gwaliorArea,
    bool? isVerified,
    bool? isOnline,
    double? rating,
    int? completedJobs,
    double? latitude,
    double? longitude,
    String? vehicleNumber,
    String? aadhaarNumber,
  }) {
    return WorkerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      trade: trade ?? this.trade,
      experienceYears: experienceYears ?? this.experienceYears,
      gwaliorArea: gwaliorArea ?? this.gwaliorArea,
      isVerified: isVerified ?? this.isVerified,
      isOnline: isOnline ?? this.isOnline,
      rating: rating ?? this.rating,
      completedJobs: completedJobs ?? this.completedJobs,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
    );
  }
}
