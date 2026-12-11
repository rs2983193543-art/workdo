enum BookingStatus {
  upcoming,
  inProgress,
  completed,
  cancelled,
}

extension BookingStatusExtension on BookingStatus {
  String get label {
    switch (this) {
      case BookingStatus.upcoming:
        return 'Upcoming';
      case BookingStatus.inProgress:
        return 'In Progress';
      case BookingStatus.completed:
        return 'Completed';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class BookingModel {
  final String id;
  final String serviceTitle;
  final String category;
  final String dateTimeSlot;
  final String userAddress;
  final int price;
  final int originalPrice;
  final int discount;
  final BookingStatus status;
  final String workerName;
  final String workerPhone;
  final double workerRating;
  final String workerEta;
  final DateTime createdAt;

  const BookingModel({
    required this.id,
    required this.serviceTitle,
    required this.category,
    required this.dateTimeSlot,
    required this.userAddress,
    required this.price,
    this.originalPrice = 0,
    this.discount = 0,
    required this.status,
    this.workerName = 'Suresh Verma',
    this.workerPhone = '+91 98260 12345',
    this.workerRating = 4.9,
    this.workerEta = '12 mins',
    required this.createdAt,
  });

  BookingModel copyWith({
    String? id,
    String? serviceTitle,
    String? category,
    String? dateTimeSlot,
    String? userAddress,
    int? price,
    int? originalPrice,
    int? discount,
    BookingStatus? status,
    String? workerName,
    String? workerPhone,
    double? workerRating,
    String? workerEta,
    DateTime? createdAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      category: category ?? this.category,
      dateTimeSlot: dateTimeSlot ?? this.dateTimeSlot,
      userAddress: userAddress ?? this.userAddress,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      discount: discount ?? this.discount,
      status: status ?? this.status,
      workerName: workerName ?? this.workerName,
      workerPhone: workerPhone ?? this.workerPhone,
      workerRating: workerRating ?? this.workerRating,
      workerEta: workerEta ?? this.workerEta,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
