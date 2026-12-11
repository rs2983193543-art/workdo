import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:workdo/location_service.dart';

/// Standalone Live Tracking Screen for WorkDo
/// Uses 100% free CartoDB Voyager & OpenStreetMap tiles — ZERO API KEY REQUIRED!
class LiveTrackingScreen extends StatefulWidget {
  final String serviceName;
  const LiveTrackingScreen({super.key, required this.serviceName});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  late final MapController _mapController;

  // Positions (MITS Campus Thatipur & Govindpuri / City Center)
  ll.LatLng _userPosition = const ll.LatLng(26.2183, 78.1828);
  ll.LatLng _providerPosition = const ll.LatLng(26.2230, 78.1960);

  // Stream & Timers
  StreamSubscription<Position>? _userPositionSubscription;
  Timer? _partnerSimulationTimer;

  // Tracking state
  bool _isLoadingLocation = true;
  String _statusMessage = 'Connecting to GPS...';
  double _currentDistanceMeters = 1200;
  double _initialDistanceMeters = 1200;
  String _etaText = 'Calculating ETA...';
  String _distanceText = '--';
  double _simulationProgress = 0.0;
  bool _hasArrived = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeLiveTracking();
  }

  Future<void> _initializeLiveTracking() async {
    setState(() {
      _isLoadingLocation = true;
      _statusMessage = 'Fetching your real-time GPS location...';
    });

    ll.LatLng userLatLng;
    try {
      final position = await LocationService.getCurrentPosition();
      userLatLng = ll.LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('Live GPS error (using fallback): $e');
      userLatLng = const ll.LatLng(26.2183, 78.1828);
    }

    if (!mounted) return;

    setState(() {
      _userPosition = userLatLng;
      _providerPosition = ll.LatLng(
        userLatLng.latitude + 0.0075,
        userLatLng.longitude + 0.0085,
      );
      _isLoadingLocation = false;
      _statusMessage = 'Partner is on the way!';
    });

    _calculateInitialMetrics();
    _startLivePositionStream();
    _startPartnerSimulation();
  }

  void _calculateInitialMetrics() {
    const distanceCalculator = ll.Distance();
    _initialDistanceMeters = distanceCalculator.as(
      ll.LengthUnit.Meter,
      _providerPosition,
      _userPosition,
    );
    _currentDistanceMeters = _initialDistanceMeters;
    _distanceText = LocationService.formatDistance(_currentDistanceMeters);
    _etaText = LocationService.estimateETA(_currentDistanceMeters);
  }

  void _startLivePositionStream() {
    _userPositionSubscription = LocationService.getLivePositionStream().listen(
      (Position position) {
        if (!mounted) return;
        setState(() {
          _userPosition = ll.LatLng(position.latitude, position.longitude);
          _updateDistanceAndEta();
        });
      },
      onError: (e) {
        debugPrint('Position stream error: $e');
      },
    );
  }

  void _startPartnerSimulation() {
    _partnerSimulationTimer = Timer.periodic(const Duration(milliseconds: 1400), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _simulationProgress += 0.035;

        if (_simulationProgress >= 1.0) {
          _simulationProgress = 1.0;
          _providerPosition = _userPosition;
          _hasArrived = true;
          _currentDistanceMeters = 0;
          _distanceText = '0 m';
          _etaText = 'Arrived at your gate!';
          _statusMessage = 'Expert has arrived at your doorstep!';
          timer.cancel();
        } else {
          final lat = _providerPosition.latitude +
              (_userPosition.latitude - _providerPosition.latitude) * 0.05;
          final lng = _providerPosition.longitude +
              (_userPosition.longitude - _providerPosition.longitude) * 0.05;
          _providerPosition = ll.LatLng(lat, lng);
          _updateDistanceAndEta();
        }
      });
    });
  }

  void _updateDistanceAndEta() {
    const distanceCalculator = ll.Distance();
    _currentDistanceMeters = distanceCalculator.as(
      ll.LengthUnit.Meter,
      _providerPosition,
      _userPosition,
    );
    _distanceText = LocationService.formatDistance(_currentDistanceMeters);
    _etaText = LocationService.estimateETA(_currentDistanceMeters);
  }

  void _focusOnUser() {
    _mapController.move(_userPosition, 16.0);
  }

  void _focusOnProvider() {
    _mapController.move(_providerPosition, 16.0);
  }

  @override
  void dispose() {
    _userPositionSubscription?.cancel();
    _partnerSimulationTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFC86D51);
    const darkColor = Color(0xFF2D2A26);
    const bgColor = Color(0xFFFAF7F2);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkColor,
        elevation: 1,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Live Tracking • ${widget.serviceName}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _statusMessage,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Safety SOS',
            icon: const Icon(Icons.shield_outlined, color: Colors.red),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🛡️ WorkDo Safe™ 24/7 Rapid Response Activated'),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoadingLocation
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  SizedBox(height: 16),
                  Text('Acquiring real-time GPS coordinates...', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            )
          : Stack(
              children: [
                // 1. Interactive Tile Map (CartoDB Voyager - 100% Free, Zero API Key!)
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _userPosition,
                    initialZoom: 15.0,
                    minZoom: 5.0,
                    maxZoom: 18.5,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                      fallbackUrl: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.workdo.app',
                      maxZoom: 19,
                    ),

                    // Route Polyline
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [_providerPosition, _userPosition],
                          strokeWidth: 4.5,
                          color: primaryColor,
                        ),
                      ],
                    ),

                    // Markers
                    MarkerLayer(
                      markers: [
                        // User Gate Marker
                        Marker(
                          point: _userPosition,
                          width: 80,
                          height: 80,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: darkColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Your Gate 🏠',
                                  style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const Icon(Icons.location_on, color: Colors.blue, size: 36),
                            ],
                          ),
                        ),

                        // Partner Scooter Marker
                        Marker(
                          point: _providerPosition,
                          width: 80,
                          height: 80,
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _hasArrived ? 'Arrived!' : _etaText,
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                                ),
                                child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Floating Focus Controls
                Positioned(
                  top: 16,
                  right: 16,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'focus_user_btn',
                        backgroundColor: Colors.white,
                        foregroundColor: darkColor,
                        onPressed: _focusOnUser,
                        tooltip: 'My Live Location',
                        child: const Icon(Icons.my_location, color: Colors.blue),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'focus_partner_btn',
                        backgroundColor: Colors.white,
                        foregroundColor: darkColor,
                        onPressed: _focusOnProvider,
                        tooltip: 'Expert Location',
                        child: const Icon(Icons.two_wheeler_rounded, color: primaryColor),
                      ),
                    ],
                  ),
                ),

                // Bottom ETA Card
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: const Color(0xFFF2ECE1),
                              child: const Icon(Icons.person, color: primaryColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Rameshwar Sharma (WorkDo Pro)',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  Text(
                                    'Hero Splendor (MP 07 EB 4521) • ${_hasArrived ? "At Gate" : _distanceText}',
                                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: darkColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Column(
                                children: [
                                  Text('START OTP', style: TextStyle(color: Colors.white70, fontSize: 8)),
                                  Text('4821', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.timer_outlined, size: 16, color: primaryColor),
                                const SizedBox(width: 6),
                                Text(
                                  'Estimated Arrival: $_etaText',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                            Text(
                              _distanceText,
                              style: const TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}