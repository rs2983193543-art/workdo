import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:workdo/core/app_colors.dart';
import 'package:workdo/core/app_constants.dart';
import 'package:workdo/core/app_state.dart';
import 'package:workdo/services/location_service.dart';
import 'package:workdo/services/osrm_routing_service.dart';

class NearbyPartnerMapMarker {
  final String id;
  final String name;
  final String trade;
  final IconData icon;
  final Color color;
  final double rating;
  final ll.LatLng location;
  final double distanceKm;

  const NearbyPartnerMapMarker({
    required this.id,
    required this.name,
    required this.trade,
    required this.icon,
    required this.color,
    required this.rating,
    required this.location,
    required this.distanceKm,
  });
}

enum MapTileSource {
  esriStreet,
  humanitarian,
  osmStandard,
  satellite,
}

class WarmMinimalistMap extends StatefulWidget {
  final bool isBroadcasting;
  final bool isTrackingActive;
  final String? activeSecurityPin;
  final ValueChanged<ll.LatLng>? onHomePinChanged;
  final ValueChanged<NearbyPartnerMapMarker>? onSelectWorker;

  const WarmMinimalistMap({
    super.key,
    this.isBroadcasting = false,
    this.isTrackingActive = false,
    this.activeSecurityPin,
    this.onHomePinChanged,
    this.onSelectWorker,
  });

  @override
  State<WarmMinimalistMap> createState() => _WarmMinimalistMapState();
}

class _WarmMinimalistMapState extends State<WarmMinimalistMap> with TickerProviderStateMixin {
  late final MapController _mapController;
  MapTileSource _selectedTileSource = MapTileSource.esriStreet;

  String get _currentTileUrl {
    switch (_selectedTileSource) {
      case MapTileSource.esriStreet:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
      case MapTileSource.humanitarian:
        return 'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png';
      case MapTileSource.osmStandard:
        return 'https://{s}.tile.openstreetmap.fr/osmfr/{z}/{x}/{y}.png';
      case MapTileSource.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
    }
  }

  String get _currentFallbackUrl {
    switch (_selectedTileSource) {
      case MapTileSource.esriStreet:
        return 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png';
      case MapTileSource.humanitarian:
      case MapTileSource.osmStandard:
      case MapTileSource.satellite:
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
    }
  }

  List<String> get _currentSubdomains {
    switch (_selectedTileSource) {
      case MapTileSource.esriStreet:
      case MapTileSource.satellite:
        return const [];
      case MapTileSource.humanitarian:
      case MapTileSource.osmStandard:
        return const ['a', 'b', 'c'];
    }
  }

  // Home Location (Customer Pin) - Defaults to MITS College Gwalior
  ll.LatLng _homeLocation = const ll.LatLng(AppConstants.mitsLat, AppConstants.mitsLng);

  // Worker Location (Defaults to City Center / Govindpuri)
  final ll.LatLng _workerStartLocation = const ll.LatLng(AppConstants.cityCenterLat, AppConstants.cityCenterLng);

  // Road Route Path
  List<ll.LatLng> _roadRoutePoints = [];
  bool _isLoadingRoute = false;

  // Simulation State
  bool _isSimulating = true;
  double _simulationProgress = 0.0;
  Timer? _simulationTimer;
  ll.LatLng _currentWorkerPos = const ll.LatLng(AppConstants.cityCenterLat, AppConstants.cityCenterLng);
  double _currentBearing = 0.0;
  double _remainingDistanceMeters = 1800;
  String _currentEta = '6 mins';
  bool _hasArrived = false;

  // Radar Animation Controller for Rapido-style pulse
  late final AnimationController _radarController;
  late final Animation<double> _radarRadiusAnim;
  late final Animation<double> _radarOpacityAnim;

  // Selected Worker Preview Modal
  NearbyPartnerMapMarker? _selectedPartner;

  // 4 Nearby Online Worker Markers within 5 km
  final List<NearbyPartnerMapMarker> _nearbyPartners = [
    const NearbyPartnerMapMarker(
      id: 'P-1',
      name: 'Rameshwar Sharma',
      trade: 'Plumber Specialist',
      icon: Icons.plumbing_rounded,
      color: AppColors.burntTerracotta,
      rating: 4.88,
      location: ll.LatLng(26.2205, 78.2045), // 1.2 km away
      distanceKm: 1.2,
    ),
    const NearbyPartnerMapMarker(
      id: 'P-2',
      name: 'Arjun Baghel',
      trade: 'Master Electrician',
      icon: Icons.bolt_rounded,
      color: AppColors.warmOchre,
      rating: 4.92,
      location: ll.LatLng(26.2370, 78.2180), // 0.9 km away
      distanceKm: 0.9,
    ),
    const NearbyPartnerMapMarker(
      id: 'P-3',
      name: 'Dharmendra Yadav',
      trade: 'Construction Labour (Mistri)',
      icon: Icons.construction_rounded,
      color: Color(0xFFD97706),
      rating: 4.80,
      location: ll.LatLng(26.2110, 78.2390), // 2.1 km away
      distanceKm: 2.1,
    ),
    const NearbyPartnerMapMarker(
      id: 'P-4',
      name: 'Sunita Ahirwar',
      trade: 'Instant Cleaner / Maid',
      icon: Icons.cleaning_services_rounded,
      color: AppColors.mode2DailyText,
      rating: 4.85,
      location: ll.LatLng(26.2415, 78.2320), // 1.5 km away
      distanceKm: 1.5,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();

    // Radar Animation Setup (Pulsing wave emanating from customer pin)
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _radarRadiusAnim = Tween<double>(begin: 300, end: 4000).animate(
      CurvedAnimation(parent: _radarController, curve: Curves.easeOutQuad),
    );
    _radarOpacityAnim = Tween<double>(begin: 0.45, end: 0.0).animate(
      CurvedAnimation(parent: _radarController, curve: Curves.easeOutQuad),
    );

    if (widget.isBroadcasting) {
      _radarController.repeat();
    }

    // Initialize Road Route & Simulation safely after layout frame to prevent setState during initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _fetchRoadSnappedRoute();
      }
    });
  }

  @override
  void didUpdateWidget(covariant WarmMinimalistMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isBroadcasting && !_radarController.isAnimating) {
      _radarController.repeat();
    } else if (!widget.isBroadcasting && _radarController.isAnimating) {
      _radarController.stop();
    }

    if (widget.isTrackingActive && !oldWidget.isTrackingActive) {
      _fetchRoadSnappedRoute();
    }
  }

  @override
  void dispose() {
    _radarController.dispose();
    _simulationTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  /// Fetches real road-snapped polyline from OSRM
  Future<void> _fetchRoadSnappedRoute() async {
    setState(() => _isLoadingRoute = true);

    final routeResult = await OsrmRoutingService.getRoadRoute(
      start: _workerStartLocation,
      end: _homeLocation,
    );

    if (mounted) {
      setState(() {
        _roadRoutePoints = routeResult.points;
        _remainingDistanceMeters = routeResult.distanceMeters;
        _currentEta = LocationService.estimateETA(routeResult.distanceMeters);
        _isLoadingRoute = false;
        _currentWorkerPos = _roadRoutePoints.isNotEmpty ? _roadRoutePoints.first : _workerStartLocation;
      });

      if (widget.isTrackingActive) {
        _startLiveMovementSimulation();
      }
    }
  }

  /// Real-time live scooter movement animation along OSRM road coordinates
  void _startLiveMovementSimulation() {
    _simulationTimer?.cancel();
    if (_roadRoutePoints.isEmpty) return;

    _simulationTimer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (!mounted || !_isSimulating) return;

      setState(() {
        _simulationProgress += 0.012; // Smooth gradual advancement
        if (_simulationProgress >= 1.0) {
          _simulationProgress = 1.0;
          _hasArrived = true;
          _currentWorkerPos = _homeLocation;
          _remainingDistanceMeters = 0;
          _currentEta = 'Arrived at your gate!';
          timer.cancel();
        } else {
          final interp = OsrmRoutingService.interpolateAlongPath(_roadRoutePoints, _simulationProgress);
          _currentWorkerPos = interp['position'] as ll.LatLng;
          _currentBearing = interp['bearing'] as double;

          const distCalc = ll.Distance();
          _remainingDistanceMeters = distCalc.as(ll.LengthUnit.Meter, _currentWorkerPos, _homeLocation);
          _currentEta = LocationService.estimateETA(_remainingDistanceMeters);
        }
      });
    });
  }

  /// Center on customer's current GPS location with smooth fly-to
  Future<void> _flyToCurrentGps() async {
    try {
      final position = await LocationService.getCurrentPosition();
      final newPos = ll.LatLng(position.latitude, position.longitude);

      setState(() {
        _homeLocation = newPos;
      });

      _mapController.move(newPos, 15.5);

      final address = await LocationService.getAddressFromCoordinates(newPos.latitude, newPos.longitude);
      AppState.setLocation(address);
      widget.onHomePinChanged?.call(newPos);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📍 Location updated to: $address'),
            backgroundColor: AppColors.burntTerracotta,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // Re-fetch route if active
      if (widget.isTrackingActive) {
        _fetchRoadSnappedRoute();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location error: $e'), backgroundColor: AppColors.statusErrorCancel),
        );
      }
    }
  }

  /// Handle map tap to move the draggable Home Pin
  void _handleMapTap(TapPosition tapPosition, ll.LatLng point) async {
    if (widget.isTrackingActive) return; // Locked during live route tracking

    setState(() {
      _homeLocation = point;
    });

    widget.onHomePinChanged?.call(point);

    final address = await LocationService.getAddressFromCoordinates(point.latitude, point.longitude);
    AppState.setLocation(address);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkTextPrimary : AppColors.deepEspresso;
    final cardBg = isDark ? AppColors.darkCard : AppColors.pureWarmWhite;

    return Container(
      color: isDark ? const Color(0xFF1E1B18) : const Color(0xFFFAF7F2),
      child: Stack(
        children: [
          // 0. Base Warm City Canvas (Guarantees rich graphics even during offline or loading)
          Positioned.fill(
            child: CustomPaint(
              painter: _WarmCityGridPainter(isDark: isDark),
            ),
          ),

          // 1. Interactive Map Engine (CartoDB Voyager with open CORS & OSM Fallback)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _homeLocation,
              initialZoom: widget.isBroadcasting ? 13.8 : 14.8,
              minZoom: 5.0,
              maxZoom: 18.5,
              onTap: _handleMapTap,
            ),
            children: [
              TileLayer(
                key: ValueKey(_selectedTileSource),
                urlTemplate: _currentTileUrl,
                fallbackUrl: _currentFallbackUrl,
                subdomains: _currentSubdomains,
                userAgentPackageName: 'com.workdo.app',
                maxZoom: 19,
              ),

              // 2. Rapido-Style Pulsing Terracotta Radar Waves (#D96B43) during Broadcast
              if (widget.isBroadcasting)
                AnimatedBuilder(
                  animation: _radarController,
                  builder: (context, _) {
                    return CircleLayer(
                      circles: [
                        // Inner pulsing wave
                        CircleMarker(
                          point: _homeLocation,
                          radius: _radarRadiusAnim.value * 0.45,
                          useRadiusInMeter: true,
                          color: AppColors.burntTerracotta.withValues(alpha: _radarOpacityAnim.value * 0.5),
                          borderColor: AppColors.burntTerracotta.withValues(alpha: _radarOpacityAnim.value),
                          borderStrokeWidth: 2.0,
                        ),
                        // Outer wide pulsing wave (5 km reach)
                        CircleMarker(
                          point: _homeLocation,
                          radius: _radarRadiusAnim.value,
                          useRadiusInMeter: true,
                          color: AppColors.burntTerracotta.withValues(alpha: _radarOpacityAnim.value * 0.25),
                          borderColor: AppColors.burntTerracotta.withValues(alpha: _radarOpacityAnim.value * 0.8),
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    );
                  },
                ),

              // 3. Road-Snapped Polyline Route (OSRM)
              if (_roadRoutePoints.isNotEmpty && (widget.isTrackingActive || widget.isBroadcasting))
                PolylineLayer(
                  polylines: [
                    // Outer glow / casing line
                    Polyline(
                      points: _roadRoutePoints,
                      strokeWidth: 7.0,
                      color: AppColors.burntTerracotta.withValues(alpha: 0.25),
                    ),
                    // Main route polyline
                    Polyline(
                      points: _roadRoutePoints,
                      strokeWidth: 4.5,
                      color: AppColors.burntTerracotta,
                    ),
                  ],
                ),

              // 4. Marker Layer: Draggable Home Pin, Nearby Workers, & Live Scooter Marker
              MarkerLayer(
                markers: [
                  // A. Customer's Custom Warm Terracotta Home Pin (🏠)
                  Marker(
                    point: _homeLocation,
                    width: 90,
                    height: 95,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.deepEspresso,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6),
                              ],
                            ),
                            child: const Text(
                              'Your Gate 🏠',
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.burntTerracotta,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.burntTerracotta.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.home_filled, color: Colors.white, size: 20),
                          ),
                          Container(
                            width: 4,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.burntTerracotta,
                              borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // B. Nearby Online Workers (Plumber, Electrician, Labour, Cleaner)
                  if (!widget.isTrackingActive)
                    ..._nearbyPartners.map((p) {
                      final isPinging = widget.isBroadcasting;
                      return Marker(
                        point: p.location,
                        width: 70,
                        height: 80,
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _selectedPartner = p);
                            widget.onSelectWorker?.call(p);
                          },
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: p.color, width: 1),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                                    ],
                                  ),
                                  child: Text(
                                    '${p.rating} ★',
                                    style: TextStyle(color: p.color, fontSize: 9, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: p.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: isPinging
                                        ? [
                                            BoxShadow(
                                              color: p.color.withValues(alpha: 0.6),
                                              blurRadius: 12,
                                              spreadRadius: 3,
                                            ),
                                          ]
                                        : [
                                            BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6),
                                          ],
                                  ),
                                  child: Icon(p.icon, color: Colors.white, size: 18),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  // C. Real-Time Moving Worker Scooter Marker (🛵) with Dynamic Bearing Rotation
                  if (widget.isTrackingActive)
                    Marker(
                      point: _currentWorkerPos,
                      width: 80,
                      height: 85,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.burntTerracotta,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _hasArrived ? 'Arrived!' : LocationService.formatDistance(_remainingDistanceMeters),
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Transform.rotate(
                              angle: (_currentBearing * 3.14159 / 180.0),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.burntTerracotta,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.burntTerracotta.withValues(alpha: 0.5),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 22),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

        // Route Loading Progress Bar
        if (_isLoadingRoute)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              minHeight: 3,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.burntTerracotta),
            ),
          ),

        // 4. Floating Map Style Selector (Top Left)
        Positioned(
          top: 14,
          left: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: cardBg.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderWarm),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<MapTileSource>(
                value: _selectedTileSource,
                isDense: true,
                icon: const Icon(Icons.layers_rounded, size: 16, color: AppColors.burntTerracotta),
                dropdownColor: cardBg,
                borderRadius: BorderRadius.circular(14),
                items: const [
                  DropdownMenuItem(
                    value: MapTileSource.esriStreet,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.alt_route_rounded, size: 14, color: AppColors.burntTerracotta),
                        SizedBox(width: 6),
                        Text('Esri Street (Fastest)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: MapTileSource.humanitarian,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.palette_rounded, size: 14, color: Color(0xFFD97706)),
                        SizedBox(width: 6),
                        Text('Warm HOT (OSM)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: MapTileSource.osmStandard,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.public_rounded, size: 14, color: AppColors.mode3ProText),
                        SizedBox(width: 6),
                        Text('OSM Standard (FR)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: MapTileSource.satellite,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.satellite_alt_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                        SizedBox(width: 6),
                        Text('Satellite HD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
                onChanged: (source) {
                  if (source != null) {
                    setState(() => _selectedTileSource = source);
                  }
                },
              ),
            ),
          ),
        ),

        // 5. Floating "📍 Use My Current GPS Location" Button (Top Right)
        Positioned(
          top: 14,
          right: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.extended(
                heroTag: 'live_gps_btn',
                backgroundColor: AppColors.pureWarmWhite,
                foregroundColor: AppColors.burntTerracotta,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.borderWarm),
                ),
                onPressed: _flyToCurrentGps,
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text(
                  'My GPS',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
              ),
              const SizedBox(height: 8),
              if (!widget.isTrackingActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.deepEspresso.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Drag 🏠 pin to set gate',
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),

        // 6. Selected Worker Mini-Card (When clicking nearby marker)
        if (_selectedPartner != null && !widget.isTrackingActive)
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.burntTerracotta, width: 1.5),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _selectedPartner!.color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_selectedPartner!.icon, color: _selectedPartner!.color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              _selectedPartner!.name,
                              style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded, size: 14, color: AppColors.statusOnlineSuccess),
                          ],
                        ),
                        Text(
                          '${_selectedPartner!.trade} • ${_selectedPartner!.distanceKm} km away',
                          style: const TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.warmOchre, size: 14),
                            const SizedBox(width: 2),
                            Text(
                              '${_selectedPartner!.rating} (Aadhaar Verified)',
                              style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _selectedPartner = null),
                  ),
                ],
              ),
            ),
          ),

        // 7. Live Telemetry & Interactive Movement Simulation Card (Active Tracking)
        if (widget.isTrackingActive)
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderWarm),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 18, offset: const Offset(0, 6)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Telemetry Metrics Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _hasArrived ? AppColors.successLight : AppColors.mode1InstantBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _hasArrived ? Icons.check_circle_rounded : Icons.two_wheeler_rounded,
                          color: _hasArrived ? AppColors.statusOnlineSuccess : AppColors.burntTerracotta,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _hasArrived ? 'At Your Gate!' : _currentEta,
                                  style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.softSand,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    LocationService.formatDistance(_remainingDistanceMeters),
                                    style: const TextStyle(
                                      color: AppColors.burntTerracotta,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Hero Splendor (MP 07 EB 4521) • 26 km/h',
                              style: TextStyle(color: AppColors.mutedTaupe, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      if (widget.activeSecurityPin != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.deepEspresso,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              const Text('START PIN', style: TextStyle(color: Colors.white70, fontSize: 8, fontWeight: FontWeight.w700)),
                              Text(
                                widget.activeSecurityPin!,
                                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Divider(color: AppColors.borderWarm),
                  const SizedBox(height: 4),

                  // Simulation Scrubbing Slider & Controls
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () {
                          setState(() {
                            _isSimulating = !_isSimulating;
                            if (_isSimulating && !_hasArrived) {
                              _startLiveMovementSimulation();
                            }
                          });
                        },
                        icon: Icon(_isSimulating ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.burntTerracotta,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Simulate Movement', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.mutedTaupe)),
                                Text('${(_simulationProgress * 100).toInt()}%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.burntTerracotta)),
                              ],
                            ),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                              ),
                              child: Slider(
                                value: _simulationProgress,
                                activeColor: AppColors.burntTerracotta,
                                inactiveColor: AppColors.borderWarm,
                                onChanged: (val) {
                                  setState(() {
                                    _simulationProgress = val;
                                    final interp = OsrmRoutingService.interpolateAlongPath(_roadRoutePoints, _simulationProgress);
                                    _currentWorkerPos = interp['position'] as ll.LatLng;
                                    _currentBearing = interp['bearing'] as double;
                                    const distCalc = ll.Distance();
                                    _remainingDistanceMeters = distCalc.as(ll.LengthUnit.Meter, _currentWorkerPos, _homeLocation);
                                    _currentEta = LocationService.estimateETA(_remainingDistanceMeters);
                                    _hasArrived = _simulationProgress >= 0.99;
                                  });
                                },
                              ),
                            ),
                          ],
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

/// Renders a warm engineering grid canvas beneath the map tiles,
/// guaranteeing that the map container never displays a blank white void
class _WarmCityGridPainter extends CustomPainter {
  final bool isDark;
  _WarmCityGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = isDark ? const Color(0xFF1E1B18) : const Color(0xFFFAF7F2);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final linePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF231F1E)).withValues(alpha: 0.045)
      ..strokeWidth = 1.0;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Subtle diagonal road artery representing Gwalior Thatipur-City Center spine
    final arteryPaint = Paint()
      ..color = AppColors.burntTerracotta.withValues(alpha: 0.08)
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.85),
      Offset(size.width * 0.9, size.height * 0.15),
      arteryPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WarmCityGridPainter oldDelegate) => oldDelegate.isDark != isDark;
}
