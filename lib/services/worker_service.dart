import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:workdo/models/worker_model.dart';

class IncomingJobOrder {
  final String orderId;
  final String customerName;
  final String customerPhone;
  final String serviceTitle;
  final String pickupAddress;
  final double distanceKm;
  final int payout;
  final int timeWindowMinutes;

  const IncomingJobOrder({
    required this.orderId,
    required this.customerName,
    required this.customerPhone,
    required this.serviceTitle,
    required this.pickupAddress,
    required this.distanceKm,
    required this.payout,
    this.timeWindowMinutes = 30,
  });
}

class WorkerService extends ChangeNotifier {
  static final WorkerService _instance = WorkerService._internal();
  factory WorkerService() => _instance;
  WorkerService._internal();

  WorkerModel _currentWorker = const WorkerModel(
    id: 'WK-GWL-501',
    name: 'Ramesh Sharma',
    phone: '+91 98262 99887',
    trade: 'Master Electrician',
    experienceYears: 8,
    gwaliorArea: 'Lashkar & MITS Area, Gwalior',
    isVerified: true,
    isOnline: true,
    rating: 4.92,
    completedJobs: 540,
    vehicleNumber: 'MP 07 EB 4521',
  );

  bool _isOnline = true;
  int _todayEarnings = 1850;
  int _todayCompletedJobs = 4;
  IncomingJobOrder? _incomingOrder;
  int _countdownSeconds = 30;
  Timer? _countdownTimer;

  WorkerModel get currentWorker => _currentWorker;
  bool get isOnline => _isOnline;
  int get todayEarnings => _todayEarnings;
  int get todayCompletedJobs => _todayCompletedJobs;
  IncomingJobOrder? get incomingOrder => _incomingOrder;
  int get countdownSeconds => _countdownSeconds;

  void toggleOnlineStatus() {
    _isOnline = !_isOnline;
    if (!_isOnline) {
      dismissIncomingOrder();
    } else {
      triggerDemoIncomingOrder();
    }
    notifyListeners();
  }

  void updateWorkerProfile(WorkerModel updated) {
    _currentWorker = updated;
    notifyListeners();
  }

  void triggerDemoIncomingOrder() {
    if (!_isOnline) return;

    _incomingOrder = const IncomingJobOrder(
      orderId: 'ORD-7891',
      customerName: 'Aditya Gupta',
      customerPhone: '+91 98261 44556',
      serviceTitle: 'Inverter Wiring & MCB Tripping Fix',
      pickupAddress: 'Near MITS College Gate 2, Gwalior',
      distanceKm: 1.2,
      payout: 399,
    );
    _countdownSeconds = 30;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdownSeconds > 0) {
        _countdownSeconds--;
        notifyListeners();
      } else {
        dismissIncomingOrder();
      }
    });
    notifyListeners();
  }

  void acceptOrder() {
    if (_incomingOrder != null) {
      _todayEarnings += _incomingOrder!.payout;
      _todayCompletedJobs += 1;
      dismissIncomingOrder();
    }
  }

  void declineOrder() {
    dismissIncomingOrder();
  }

  void dismissIncomingOrder() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _incomingOrder = null;
    notifyListeners();
  }
}
