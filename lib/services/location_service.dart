import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LocationResult {
  final double latitude;
  final double longitude;
  final String address;
  final bool isMocked;

  LocationResult({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.isMocked,
  });
}

class LocationService {
  static Future<LocationResult?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied, we cannot request permissions.');
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      String addressStr = 'Alamat tidak ditemukan';
      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          Placemark place = placemarks.first;
          addressStr = '${place.street}, ${place.subLocality}, ${place.locality}, ${place.subAdministrativeArea}, ${place.administrativeArea}';
        }
      } catch (e) {
        print('Error native geocoding: $e');
        try {
          final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}');
          final response = await http.get(url, headers: {
            'User-Agent': 'VehicleInspectionApp/1.0'
          });
          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            if (data['display_name'] != null) {
              addressStr = data['display_name'];
            }
          }
        } catch (fallbackErr) {
          print('Error fallback geocoding: $fallbackErr');
        }
      }

      return LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        address: addressStr,
        isMocked: position.isMocked,
      );
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }
}
