// lib/customer_widgets/location_picker_bottom_sheet.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../app/data/services/geocoding/universal_geocoding.dart' as geo;
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';

import '../app/utils/app_colors.dart';
import 'custom_button.dart';

class LocationPickerBottomSheet extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final Function(double lat, double lng, Map<String, String> address)
  onLocationSelected;

  const LocationPickerBottomSheet({
    Key? key,
    this.initialLat,
    this.initialLng,
    required this.onLocationSelected,
  }) : super(key: key);

  @override
  State<LocationPickerBottomSheet> createState() =>
      _LocationPickerBottomSheetState();
}

class _LocationPickerBottomSheetState extends State<LocationPickerBottomSheet> {
  GoogleMapController? _mapController;
  LatLng _currentPosition = const LatLng(
    20.5937,
    78.9629,
  ); // India center default
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  final Location _location = Location();

  @override
  void initState() {
    super.initState();

    // Set initial position from previous selection (if exists)
    if (widget.initialLat != null && widget.initialLng != null) {
      _currentPosition = LatLng(widget.initialLat!, widget.initialLng!);
    }

    // Only try to get current location if NO previous location was passed
    if (widget.initialLat == null || widget.initialLng == null) {
      _checkAndRequestLocationPermission();
    }
    // Otherwise: do nothing → keep the previously selected location
  }

  Future<void> _checkAndRequestLocationPermission() async {
    setState(() => _isLoading = true);

    // On Flutter Web, request the position directly. The browser itself
    // displays the permission prompt. This intentionally avoids
    // location.hasPermission()/requestPermission(), whose location_web 6.x
    // implementation can throw a Permissions API TypeError in Chrome.
    if (kIsWeb) {
      try {
        final LocationData data = await _location.getLocation();
        if (data.latitude != null && data.longitude != null) {
          final LatLng current = LatLng(data.latitude!, data.longitude!);
          if (widget.initialLat == null || widget.initialLng == null) {
            _moveToPosition(current);
            Get.snackbar(
              "Location Found",
              "Moved to your current location",
              backgroundColor: Colors.green,
              colorText: Colors.white,
            );
          }
        }
      } catch (e) {
        Get.snackbar(
          "Location unavailable",
          "Allow location access in the browser and try again",
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
      return;
    }

    bool serviceEnabled = await _location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _location.requestService();
    }
    if (!serviceEnabled) {
      Get.snackbar("Location Off", "Enable location to detect your position");
      setState(() => _isLoading = false);
      return;
    }

    PermissionStatus permission = await _location.hasPermission();
    if (permission == PermissionStatus.denied) {
      permission = await _location.requestPermission();
    }

    if (permission == PermissionStatus.granted ||
        permission == PermissionStatus.grantedLimited) {
      try {
        final LocationData data = await _location.getLocation();
        final LatLng current = LatLng(data.latitude!, data.longitude!);

        // Only move if we don't already have a selected position
        if (widget.initialLat == null || widget.initialLng == null) {
          _moveToPosition(current);
          Get.snackbar(
            "Location Found",
            "Moved to your current location",
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }
      } catch (e) {
        Get.snackbar("Error", "Failed to get location");
      }
    } else if (permission == PermissionStatus.deniedForever) {
      Get.snackbar(
        "Permission Denied",
        "Enable location permission in settings",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        mainButton: TextButton(
          onPressed: () => _location.requestPermission(),
          child: const Text(
            "Open Settings",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  Future<void> _searchPlace(String query) async {
    if (query.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      List<geo.GeoLocation> locations = await geo.locationFromAddress(query);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        _moveToPosition(LatLng(loc.latitude, loc.longitude));
      }
    } catch (e) {
      Get.snackbar("Error", "Place not found");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _moveToPosition(LatLng pos) {
    _mapController?.animateCamera(CameraUpdate.newLatLng(pos));
    setState(() => _currentPosition = pos);
  }

  Future<Map<String, String>> _getAddressFromLatLng(LatLng position) async {
    try {
      List<geo.GeoPlacemark> placemarks = await geo.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        return {
          'street_number': p.street ?? '',
          'route': p.thoroughfare ?? '',
          'sublocality': p.subLocality ?? '',
          'neighborhood': p.subAdministrativeArea ?? '',
          'locality': p.locality ?? '',
          'administrative_area_level_2': p.administrativeArea ?? '',
          'postal_code': p.postalCode ?? '',
        };
      }
    } catch (e) {
      debugPrint("Geocoding error: $e");
    }
    return {};
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Get.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 50,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              "Pick Shop Location",
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search place (e.g., MG Road, Mumbai)...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    _isLoading
                        ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onSubmitted: _searchPlace,
            ),
          ),
          const SizedBox(height: 12),

          // Map
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _currentPosition,
                    zoom: 15,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: (latLng) => _moveToPosition(latLng),
                  markers: {
                    Marker(
                      markerId: const MarkerId("shop_location"),
                      position: _currentPosition,
                      draggable: true,
                      onDragEnd: (newPos) => _moveToPosition(newPos),
                    ),
                  },
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                ),
                // Center Pin Icon
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Icon(
                      Icons.location_pin,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Confirm Button
          Padding(
            padding: const EdgeInsets.all(20),
            child: CustomButton(
              text: "Confirm Location",
              onPressed: () async {
                setState(() => _isLoading = true);
                final address = await _getAddressFromLatLng(_currentPosition);
                widget.onLocationSelected(
                  _currentPosition.latitude,
                  _currentPosition.longitude,
                  address,
                );
                Navigator.of(context).pop();
              },
              isLoading: _isLoading,
              height: 52,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }
}
