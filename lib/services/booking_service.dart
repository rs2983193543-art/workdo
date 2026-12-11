import 'package:flutter/foundation.dart';
import 'package:workdo/models/booking_model.dart';

class BookingService extends ChangeNotifier {
  static final BookingService _instance = BookingService._internal();
  factory BookingService() => _instance;
  BookingService._internal();

  final List<BookingModel> _bookings = [
    BookingModel(
      id: 'BK-1082',
      serviceTitle: 'Deep Home Cleaning',
      category: 'Cleaning',
      dateTimeSlot: 'Tomorrow, 10:00 AM (Morning Slot)',
      userAddress: 'City Center, Gwalior',
      price: 479,
      originalPrice: 599,
      discount: 120,
      status: BookingStatus.upcoming,
      workerName: 'Suresh Verma',
      workerPhone: '+91 98260 12345',
      workerRating: 4.9,
      workerEta: '12 mins',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
    BookingModel(
      id: 'BK-1075',
      serviceTitle: 'Split AC Servicing',
      category: 'AC Repair',
      dateTimeSlot: 'Today, 4:00 PM (Evening Slot)',
      userAddress: 'MITS College Campus, Gwalior',
      price: 399,
      originalPrice: 499,
      discount: 100,
      status: BookingStatus.upcoming,
      workerName: 'Rajesh Prajapati',
      workerPhone: '+91 94251 67890',
      workerRating: 4.8,
      workerEta: '5 mins',
      createdAt: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    BookingModel(
      id: 'BK-1051',
      serviceTitle: 'Electrician Switchboard Repair',
      category: 'Electrician',
      dateTimeSlot: 'Yesterday, 2:30 PM',
      userAddress: 'Lashkar, Gwalior',
      price: 299,
      originalPrice: 349,
      discount: 50,
      status: BookingStatus.completed,
      workerName: 'Manoj Kushwah',
      workerPhone: '+91 751 223344',
      workerRating: 4.9,
      workerEta: 'Arrived',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  List<BookingModel> get allBookings => List.unmodifiable(_bookings);

  List<BookingModel> get upcomingBookings =>
      _bookings.where((b) => b.status == BookingStatus.upcoming || b.status == BookingStatus.inProgress).toList();

  List<BookingModel> get completedBookings =>
      _bookings.where((b) => b.status == BookingStatus.completed || b.status == BookingStatus.cancelled).toList();

  void addBooking({
    required String serviceTitle,
    required String category,
    required String dateTimeSlot,
    required String userAddress,
    required int price,
    int originalPrice = 0,
    int discount = 0,
    String workerName = 'Suresh Verma (WorkDo Safe)',
    String workerPhone = '+91 98260 12345',
  }) {
    final newBooking = BookingModel(
      id: 'BK-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      serviceTitle: serviceTitle,
      category: category,
      dateTimeSlot: dateTimeSlot,
      userAddress: userAddress,
      price: price,
      originalPrice: originalPrice,
      discount: discount,
      status: BookingStatus.upcoming,
      workerName: workerName,
      workerPhone: workerPhone,
      workerRating: 4.9,
      workerEta: '10 mins',
      createdAt: DateTime.now(),
    );

    _bookings.insert(0, newBooking);
    notifyListeners();
  }

  void cancelBooking(String id) {
    final index = _bookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _bookings[index] = _bookings[index].copyWith(status: BookingStatus.cancelled);
      notifyListeners();
    }
  }

  void completeBooking(String id) {
    final index = _bookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _bookings[index] = _bookings[index].copyWith(status: BookingStatus.completed);
      notifyListeners();
    }
  }
}
