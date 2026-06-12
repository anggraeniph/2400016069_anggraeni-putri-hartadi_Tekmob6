// lib/models/report_model.dart

class Report {
  final int? id;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final String? imagePath;
  final String createdAt;
  final String status; // 'sinkron' atau 'tertunda'

  Report({
    this.id,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.imagePath,
    required this.createdAt,
    this.status = 'tertunda',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'imagePath': imagePath,
      'createdAt': createdAt,
      'status': status,
    };
  }

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'],
      title: map['title'],
      description: map['description'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      imagePath: map['imagePath'],
      createdAt: map['createdAt'],
      status: map['status'] ?? 'tertunda',
    );
  }

  /// Format lokasi untuk ditampilkan
  String get locationDisplay {
    final lat = latitude >= 0
        ? '${latitude.toStringAsFixed(4)}° N'
        : '${latitude.abs().toStringAsFixed(4)}° S';
    final lng = longitude >= 0
        ? '${longitude.toStringAsFixed(4)}° E'
        : '${longitude.abs().toStringAsFixed(4)}° W';
    return '$lat, $lng';
  }
}
