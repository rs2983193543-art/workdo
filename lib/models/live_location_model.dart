class LiveLocationModel {
  final double latitude;
  final double longitude;
  final String address;
  final double heading;
  final double speed;
  final DateTime timestamp;

  const LiveLocationModel({
    required this.latitude,
    required this.longitude,
    required this.address,
    this.heading = 0.0,
    this.speed = 0.0,
    required this.timestamp,
  });
}
