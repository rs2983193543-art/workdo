import 'package:workdo/models/material_item_model.dart';
import 'package:workdo/models/worker_model.dart';

enum InstantJobStatus {
  searching,      // Customer searching on radar map
  counterOffered, // Worker sent counter-bid
  accepted,       // Worker accepted offer or Customer accepted counter-bid
  inProgress,     // PIN verified, work in progress
  completed,      // Work finished, cash/UPI collected
  cancelled,
}

extension InstantJobStatusExtension on InstantJobStatus {
  String get label {
    switch (this) {
      case InstantJobStatus.searching:
        return 'Finding Nearby Partner';
      case InstantJobStatus.counterOffered:
        return 'Counter-Offer Received';
      case InstantJobStatus.accepted:
        return 'Partner En Route';
      case InstantJobStatus.inProgress:
        return 'Work In Progress';
      case InstantJobStatus.completed:
        return 'Completed';
      case InstantJobStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class InstantJobModel {
  final String id;
  final String serviceType;
  final String customerName;
  final String customerPhone;
  final String address;
  final String problemText;
  final bool hasVoiceNote;
  final String voiceTranscript;
  final String originalTranscript;
  final String aiTranslatedTranscript;
  final String customerSpokenLanguage; // e.g. 'English (Customer)'
  final String workerPreferredLanguage; // e.g. 'Hindi (Partner)'
  final String? problemPhotoUrl;
  final int baseEstimatedPrice;
  int customerOfferPrice;
  int safetyFee; // WorkDo Safety & Insurance Platform Fee (e.g. ₹19 / $2)
  int? workerCounterOffer;
  InstantJobStatus status;
  final String securityPin; // 4-digit PIN e.g. '4829'
  WorkerModel? assignedWorker;
  final List<MaterialOrderModel> materialOrders;
  final DateTime createdAt;

  InstantJobModel({
    required this.id,
    required this.serviceType,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.problemText,
    this.hasVoiceNote = true,
    this.voiceTranscript = "Bhaiya bathroom ka pipe phat gaya hai, paani ruk nahi raha. Jaldi aao!",
    this.originalTranscript = "Hello, our master bathroom flush pipe has cracked and water is continuously leaking. Please come quickly with plumbing tools!",
    this.aiTranslatedTranscript = "नमस्ते भैया, हमारे मास्टर बाथरूम का पाइप फट गया है और पानी लगातार बह रहा है। कृपया प्लंबिंग टूल्स के साथ जल्दी आएं!",
    this.customerSpokenLanguage = "English (Customer)",
    this.workerPreferredLanguage = "Hindi (Worker)",
    this.problemPhotoUrl,
    required this.baseEstimatedPrice,
    required this.customerOfferPrice,
    this.safetyFee = 19,
    this.workerCounterOffer,
    this.status = InstantJobStatus.searching,
    required this.securityPin,
    this.assignedWorker,
    List<MaterialOrderModel>? materialOrders,
    required this.createdAt,
  }) : materialOrders = materialOrders ?? [];

  int get totalCustomerBill => customerOfferPrice + safetyFee;

  InstantJobModel copyWith({
    String? id,
    String? serviceType,
    String? customerName,
    String? customerPhone,
    String? address,
    String? problemText,
    bool? hasVoiceNote,
    String? voiceTranscript,
    String? originalTranscript,
    String? aiTranslatedTranscript,
    String? customerSpokenLanguage,
    String? workerPreferredLanguage,
    String? problemPhotoUrl,
    int? baseEstimatedPrice,
    int? customerOfferPrice,
    int? safetyFee,
    int? workerCounterOffer,
    InstantJobStatus? status,
    String? securityPin,
    WorkerModel? assignedWorker,
    List<MaterialOrderModel>? materialOrders,
    DateTime? createdAt,
  }) {
    return InstantJobModel(
      id: id ?? this.id,
      serviceType: serviceType ?? this.serviceType,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      address: address ?? this.address,
      problemText: problemText ?? this.problemText,
      hasVoiceNote: hasVoiceNote ?? this.hasVoiceNote,
      voiceTranscript: voiceTranscript ?? this.voiceTranscript,
      originalTranscript: originalTranscript ?? this.originalTranscript,
      aiTranslatedTranscript: aiTranslatedTranscript ?? this.aiTranslatedTranscript,
      customerSpokenLanguage: customerSpokenLanguage ?? this.customerSpokenLanguage,
      workerPreferredLanguage: workerPreferredLanguage ?? this.workerPreferredLanguage,
      problemPhotoUrl: problemPhotoUrl ?? this.problemPhotoUrl,
      baseEstimatedPrice: baseEstimatedPrice ?? this.baseEstimatedPrice,
      customerOfferPrice: customerOfferPrice ?? this.customerOfferPrice,
      safetyFee: safetyFee ?? this.safetyFee,
      workerCounterOffer: workerCounterOffer ?? this.workerCounterOffer,
      status: status ?? this.status,
      securityPin: securityPin ?? this.securityPin,
      assignedWorker: assignedWorker ?? this.assignedWorker,
      materialOrders: materialOrders ?? this.materialOrders,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
