import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/models/booking_model.dart';
import 'package:workdo/services/location_service.dart';
import 'package:workdo/widgets/status_badge.dart';

class LiveTrackingScreen extends StatefulWidget {
  final BookingModel? booking;

  const LiveTrackingScreen({super.key, this.booking});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  Timer? _movementTimer;

  // Locations: User destination (e.g. MITS College Gwalior) and Partner start (City Center)
  final ll.LatLng _userLocation = const ll.LatLng(AppConstants.mitsLat, AppConstants.mitsLng);
  ll.LatLng _partnerLocation = const ll.LatLng(AppConstants.cityCenterLat, AppConstants.cityCenterLng);

  late double _currentDistanceMeters;
  late String _currentEta;
  bool _hasArrived = false;
  double _stepProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _calculateDistanceAndEta();
    _startPartnerMovementSimulation();
  }

  void _calculateDistanceAndEta() {
    const distanceCalculator = ll.Distance();
    _currentDistanceMeters = distanceCalculator.as(
      ll.LengthUnit.Meter,
      _partnerLocation,
      _userLocation,
    );
    _currentEta = LocationService.estimateETA(_currentDistanceMeters);
  }

  void _startPartnerMovementSimulation() {
    _movementTimer = Timer.periodic(const Duration(milliseconds: 1800), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _stepProgress += 0.04;
        if (_stepProgress >= 1.0) {
          _stepProgress = 1.0;
          _partnerLocation = _userLocation;
          _hasArrived = true;
          _currentDistanceMeters = 0;
          _currentEta = 'Arrived at your location';
          timer.cancel();
        } else {
          // Interpolate partner position towards user location
          final lat = AppConstants.cityCenterLat +
              (AppConstants.mitsLat - AppConstants.cityCenterLat) * _stepProgress;
          final lng = AppConstants.cityCenterLng +
              (AppConstants.mitsLng - AppConstants.cityCenterLng) * _stepProgress;
          _partnerLocation = ll.LatLng(lat, lng);
          _calculateDistanceAndEta();
        }
      });
    });
  }

  @override
  void dispose() {
    _movementTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _recenterOnPartner() {
    _mapController.move(_partnerLocation, 15.0);
  }

  void _recenterOnUser() {
    _mapController.move(_userLocation, 15.0);
  }

  void _showSosDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 8),
              Text('WorkDo Emergency SOS'),
            ],
          ),
          content: const Text(
            'In case of emergency or safety concerns in Gwalior, our 24x7 Safety Response Team and Local Police support are available instantly.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Safety Alert Dispatched to WorkDo Gwalior Control Room.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Call Safety Team'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.warmCream : AppColors.darkCharcoal;
    final cardBg = isDark ? AppColors.darkCharcoal : Colors.white;

    final expertName = widget.booking?.workerName ?? 'Suresh Verma (WorkDo Safe)';
    final serviceTitle = widget.booking?.serviceTitle ?? 'Home Service';
    final targetAddress = widget.booking?.userAddress ?? 'MITS College Campus, Gwalior';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Live Tracking • $serviceTitle',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Safety SOS',
            icon: const Icon(Icons.shield_outlined, color: AppColors.error),
            onPressed: _showSosDialog,
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. OpenStreetMap Tile Map using flutter_map (zero white screen)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _partnerLocation,
              initialZoom: 14.5,
              minZoom: 5.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
                fallbackUrl: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.workdo.app',
                maxZoom: 19,
              ),

              // Dashed Route Polyline
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [_partnerLocation, _userLocation],
                    strokeWidth: 4.0,
                    color: AppColors.warmTerracotta,
                    pattern: StrokePattern.dashed(segments: const [12, 8]),
                  ),
                ],
              ),

              // Markers for Partner & User
              MarkerLayer(
                markers: [
                  // Partner Marker (Moving)
                  Marker(
                    point: _partnerLocation,
                    width: 60,
                    height: 60,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.warmTerracotta,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.warmTerracotta.withValues(alpha: 0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.delivery_dining_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.darkCharcoal,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Expert',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // User Destination Marker
                  Marker(
                    point: _userLocation,
                    width: 50,
                    height: 50,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.darkCharcoal,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.home_filled,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.darkCharcoal, width: 0.8),
                          ),
                          child: const Text(
                            'You',
                            style: TextStyle(
                              color: AppColors.darkCharcoal,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          // 2. Floating Top Dynamic Status & ETA Card
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _hasArrived
                          ? AppColors.successLight
                          : AppColors.warmTerracotta.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _hasArrived ? Icons.check_circle_rounded : Icons.two_wheeler_rounded,
                      color: _hasArrived ? AppColors.success : AppColors.warmTerracotta,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _hasArrived ? 'Arrived!' : _currentEta,
                              style: TextStyle(
                                color: fg,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!_hasArrived)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.lightTerracotta,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  LocationService.formatDistance(_currentDistanceMeters),
                                  style: const TextStyle(
                                    color: AppColors.warmTerracotta,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _hasArrived
                              ? 'Expert is at your doorstep'
                              : 'Heading towards $targetAddress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Map Controls (Recenter, Zoom)
          Positioned(
            right: 16,
            bottom: 220,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'recenter_partner',
                  backgroundColor: cardBg,
                  onPressed: _recenterOnPartner,
                  tooltip: 'Center on Expert',
                  child: const Icon(Icons.navigation_rounded, color: AppColors.warmTerracotta),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'recenter_user',
                  backgroundColor: cardBg,
                  onPressed: _recenterOnUser,
                  tooltip: 'Center on My Home',
                  child: Icon(Icons.my_location_rounded, color: fg),
                ),
              ],
            ),
          ),

          // 4. Floating Bottom Partner Details Sheet
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.warmTerracotta.withValues(alpha: 0.15),
                        child: const Icon(Icons.person_rounded, size: 30, color: AppColors.warmTerracotta),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    expertName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: fg,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Row(
                              children: [
                                WorkDoSafeBadge(size: 12),
                                SizedBox(width: 8),
                                Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
                                SizedBox(width: 2),
                                Text(
                                  '4.9 (520+ jobs)',
                                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Divider(color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight),
                  const SizedBox(height: 10),

                  // Call & Message Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Calling Expert Suresh Verma at +91 98260 12345...'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
                          label: const Text('Call Expert'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: fg,
                            side: BorderSide(
                              color: isDark ? const Color(0xFF3D3A35) : AppColors.cardBorderLight,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Opening WorkDo In-App Chat with Suresh Verma...'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                          label: const Text('Message'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warmTerracotta,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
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
