import 'startup_work.dart';
import 'geocoding/universal_geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

import '../services/hive_service.dart';

class GlobalLocationService extends GetxService {
  static GlobalLocationService get to => Get.find();

  final RxDouble latitude = 0.0.obs;
  final RxDouble longitude = 0.0.obs;
  final RxDouble radius = 10.0.obs; // Default 1 km
  final RxString city = ''.obs;
  final RxString area = ''.obs;
  final RxString displayLocation = 'Select Location'.obs;

  final _isInitialized = false.obs;

  // In initialize():
  Future<void> initialize() async {
    if (_isInitialized.value) {
      print("LocationService already initialized → skipping");
      return;
    }

    print("GlobalLocationService initialize() started");

    final saved = HiveService.getSavedLocation();

    if (saved != null) {


      // ← Use the keys that actually exist in the map returned by getSavedLocation()
      latitude.value = (saved['latitude'] as num?)?.toDouble() ?? 0.0;
      longitude.value = (saved['longitude'] as num?)?.toDouble() ?? 0.0;
      radius.value = (saved['radiusKm'] as num?)?.toDouble() ?? 10.0;

      city.value = saved['city'] as String? ?? 'Unknown City';
      area.value = saved['area'] as String? ?? 'Unknown Area';


      _updateDisplay();
    } else {
      print("No saved location found in Hive → fetching current");
      await _gps.run(_readLocation);
    }

    _isInitialized.value = true;
    print("GlobalLocationService initialize() completed");
  }

  final _gps = SharedWork();

  Future<void> fetchCurrentLocation() async {
    if (!await _gps.run(_readLocation) && Get.overlayContext != null) {
      Get.snackbar('Location unavailable', 'Check location permission or select a location.');
    }
  }

  Future<bool> _readLocation() async {
    try {
      if (!await _handlePermission()) return false;
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 12),
      );
      latitude.value = position.latitude;
      longitude.value = position.longitude;
      await _reverseGeocode();
      _updateDisplay();
      _saveToHive();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setLocation(double lat, double lng, double newRadius) async {
    latitude.value = lat;
    longitude.value = lng;
    radius.value = newRadius.clamp(0.1, 50.0); // Optional: reasonable range
    await _reverseGeocode();
    _updateDisplay();
    _saveToHive();
  }

  Future<void> _reverseGeocode() async {
    if (latitude.value == 0.0 && longitude.value == 0.0) {
      city.value = 'Unknown';
      area.value = 'Unknown';
      return;
    }

    try {
      final placemarks = await placemarkFromCoordinates(
        latitude.value,
        longitude.value,
      ).timeout(const Duration(seconds: 5));
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        city.value = place.locality ?? 'Unknown City';
        area.value =
            place.subLocality ?? place.subAdministrativeArea ?? 'Unknown Area';
      }
    } catch (e) {
      print('Geocoding error: $e');
      city.value = 'Unknown';
      area.value = 'Unknown';
    }
  }

  void _updateDisplay() {
    displayLocation.value =
        area.value.isEmpty ? city.value : '${area.value}, ${city.value}';
  }

  Future<bool> _handlePermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  void _saveToHive() {

    HiveService.saveLocation(
      latitude: latitude.value,
      longitude: longitude.value,
      radiusKm: radius.value,
      city: city.value,
      area: area.value,
    );
  }

  // NEW: Calculate distance in km between user and any point
  double calculateDistance(double shopLat, double shopLng) {
    if (latitude.value == 0.0 || longitude.value == 0.0) return 9999.0;

    return Geolocator.distanceBetween(
          latitude.value,
          longitude.value,
          shopLat,
          shopLng,
        ) /
        1000; // meters → km
  }

  bool isWithinRadius(double shopLat, double shopLng) {
    final distance = calculateDistance(shopLat, shopLng);
    return distance <= radius.value;
  }
}
