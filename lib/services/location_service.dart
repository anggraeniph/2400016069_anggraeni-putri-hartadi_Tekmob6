// lib/services/location_service.dart

import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Mendapatkan posisi GPS saat ini.
  /// Menangani semua skenario izin secara eksplisit.
  static Future<Position> getCurrentLocation() async {
    // 1. Periksa apakah layanan lokasi aktif
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
        'Layanan lokasi/GPS tidak aktif. '
        'Mohon aktifkan GPS di pengaturan perangkat Anda.',
      );
    }

    // 2. Periksa & minta izin
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Izin akses lokasi ditolak oleh pengguna. '
          'Aplikasi memerlukan izin lokasi untuk mencatat koordinat laporan.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Izin akses lokasi ditolak secara permanen. '
        'Silakan aktifkan izin lokasi secara manual melalui Pengaturan Aplikasi.',
      );
    }

    // 3. Dapatkan posisi dengan akurasi tinggi
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Format koordinat menjadi string yang mudah dibaca
  static String formatCoordinates(double lat, double lng) {
    final latDir = lat >= 0 ? 'N' : 'S';
    final lngDir = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(4)}° $latDir, '
        '${lng.abs().toStringAsFixed(4)}° $lngDir';
  }
}
