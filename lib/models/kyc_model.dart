enum KycStatus {
  pending,
  approved,
  rejected,
}

class KycApplicationModel {
  final String id;
  final String workerName;
  final String phone;
  final String trade;
  final String aadhaarNumber;
  final int experienceYears;
  final String gwaliorArea;
  final String voiceIntroText;
  KycStatus status;
  final DateTime submittedAt;

  KycApplicationModel({
    required this.id,
    required this.workerName,
    required this.phone,
    required this.trade,
    required this.aadhaarNumber,
    required this.experienceYears,
    required this.gwaliorArea,
    required this.voiceIntroText,
    this.status = KycStatus.pending,
    required this.submittedAt,
  });
}
