import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/services/geocoding/universal_geocoding.dart' as geocoding;
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:shimmer/shimmer.dart';

import '../../../data/services/customer_global_location_service.dart';
import '../../../utils/app_colors.dart';

class CustomerLocationPickerPage extends StatefulWidget {
  const CustomerLocationPickerPage({super.key});

  @override
  State<CustomerLocationPickerPage> createState() =>
      _CustomerLocationPickerPageState();
}

class _CustomerLocationPickerPageState
    extends State<CustomerLocationPickerPage> {
  final GlobalLocationService locationService =
      Get.find<GlobalLocationService>();

  GoogleMapController? mapController;

  final Rx<LatLng> selectedPosition = Rx<LatLng>(
    const LatLng(28.7041, 77.1025),
  );
  final RxDouble selectedRadiusMeters = 1000.0.obs;

  final TextEditingController placesController = TextEditingController();
  final Rx<Set<Circle>> circles = Rx<Set<Circle>>({});
  final Rx<Set<Marker>> markers = Rx<Set<Marker>>({});

  final RxBool isMapLoading = true.obs;

  BitmapDescriptor? _defaultMarkerIcon;
  BitmapDescriptor? _selectedMarkerIcon;

  static const double minRadiusMeters = 100.0;
  static const double maxRadiusMeters = 10000.0;
  static const double defaultRadiusMeters = 10000.0;
  final RxBool isConfirming = false.obs;
  final Location location = Location();

  @override
  void dispose() {
    mapController = null;
    _changes.dispose();
    placesController.dispose();
    super.dispose();
  }

  late final Worker _changes;
  @override
  void initState() {
    super.initState();

    _handleLocationPermission();
    _loadMarkerIcons();

    // Always try current location first
    _tryLoadCurrentOrSaved();

    _changes = everAll([selectedPosition, selectedRadiusMeters], (_) {
      _updateCircleAndMarker();
    });

    _updateCircleAndMarker(useSelectedStyle: true);
  }

  Future<void> _tryLoadCurrentOrSaved() async {
    isMapLoading.value = true;

    // Prefer saved location (already loaded in main.dart)
    if (locationService.latitude.value != 0.0 &&
        locationService.longitude.value != 0.0) {
      selectedPosition.value = LatLng(
        locationService.latitude.value,
        locationService.longitude.value,
      );
      selectedRadiusMeters.value = (locationService.radius.value * 1000).clamp(
        minRadiusMeters,
        maxRadiusMeters,
      );
    } else {
      // Only fetch current if truly nothing saved
      await locationService.fetchCurrentLocation();
      if (!mounted) return;

      if (locationService.latitude.value != 0.0) {
        selectedPosition.value = LatLng(
          locationService.latitude.value,
          locationService.longitude.value,
        );
        selectedRadiusMeters.value = (locationService.radius.value * 1000)
            .clamp(minRadiusMeters, maxRadiusMeters);
      } else {
        // Very rare fallback (only if permission denied + no saved)
        selectedPosition.value = const LatLng(
          21.1458,
          79.0882,
        ); // Nagpur approx
      }
    }

    if (mounted) isMapLoading.value = false;

    // Always move camera to final position
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(selectedPosition.value, 14),
    );

    _updateCircleAndMarker(useSelectedStyle: true);
  }

  Future<bool> _handleLocationPermission() async {
    // Browser geolocation asks for permission when location is requested.
    // Avoid location.hasPermission() on web because location_web 6.x can
    // throw a Permissions API TypeError in Chrome.
    if (kIsWeb) return true;

    final location = Location();

    bool serviceEnabled = await location.serviceEnabled();
    if (!mounted) return false;
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!mounted) return false;
    }
    if (!serviceEnabled) return false;

    var permission = await location.hasPermission();
    if (!mounted) return false;
    if (permission == PermissionStatus.denied) {
      permission = await location.requestPermission();
      if (!mounted) return false;
      if (permission != PermissionStatus.granted) return false;
    }

    return true;
  }

  Future<void> _loadMarkerIcons() async {
    _defaultMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueRed,
    );
    _selectedMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueAzure,
    );

    // Force update after loading
    if (mounted) setState(() {});
  }

  void _updateCircleAndMarker({bool useSelectedStyle = false}) {
    final pos = selectedPosition.value;

    circles.value = {
      Circle(
        circleId: const CircleId('search_radius'),
        center: pos,
        radius: selectedRadiusMeters.value,
        fillColor: AppColors.primary.withOpacity(0.15),
        strokeColor: AppColors.primary,
        strokeWidth: 2,
      ),
    };

    final icon = useSelectedStyle ? _selectedMarkerIcon : _defaultMarkerIcon;

    markers.value = {
      Marker(
        markerId: const MarkerId('selected'),
        position: pos,
        icon:
            icon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        anchor: const Offset(0.5, 1), // bottom center
      ),
    };
  }

  String formatRadius(double meters) {
    if (meters < 1000) return '${meters.toInt()} m';
    final km = meters / 1000;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black87,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        title: const Text(
          'Set Your Location',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                'Search or tap on the map to select your location.\nAdjust the radius to control shop visibility range.',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),

            _buildSearchField(),

            const SizedBox(height: 16),

            // Radius control
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Search Radius',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Obx(
                        () => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            formatRadius(selectedRadiusMeters.value),
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Obx(
                    () => Slider(
                      value: selectedRadiusMeters.value,
                      min: minRadiusMeters,
                      max: maxRadiusMeters,
                      divisions: 30,
                      label: formatRadius(selectedRadiusMeters.value),
                      activeColor: AppColors.primary,
                      inactiveColor: Colors.grey[300],
                      onChanged: (v) => selectedRadiusMeters.value = v,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── MAP ────────────────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: Get.height * 0.45,
                  child: Stack(
                    children: [
                      Obx(
                        () => GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: selectedPosition.value,
                            zoom: 14,
                          ),
                          onMapCreated: (controller) {
                            if (!mounted) return;
                            mapController = controller;
                            Future.delayed(
                              const Duration(milliseconds: 600),
                              () {
                                if (!mounted) return;
                                isMapLoading.value = false;
                                _updateCircleAndMarker(useSelectedStyle: true);
                              },
                            );
                          },
                          onTap: (latLng) {
                            selectedPosition.value = latLng;
                            mapController?.animateCamera(
                              CameraUpdate.newLatLng(latLng),
                            );
                            // After tap → default style (user is still choosing)
                            _updateCircleAndMarker(useSelectedStyle: false);
                          },
                          markers: markers.value,
                          circles: circles.value,
                          zoomControlsEnabled: true,
                          zoomGesturesEnabled: true,
                          myLocationEnabled: true,
                          myLocationButtonEnabled: true,
                        ),
                      ),

                      // Loading shimmer
                      Obx(
                        () =>
                            isMapLoading.value
                                ? Shimmer.fromColors(
                                  baseColor: Colors.grey[300]!,
                                  highlightColor: Colors.grey[100]!,
                                  child: Container(
                                    color: Colors.white,
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                            valueColor: AlwaysStoppedAnimation(
                                              AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Loading Map...',
                                            style: TextStyle(
                                              color: Colors.grey[700],
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                                : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Buttons
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.my_location, size: 20),
                      label: const Text('Use Current'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        isMapLoading.value = true;
                        await locationService.fetchCurrentLocation();
                        if (!mounted) return;

                        selectedPosition.value = LatLng(
                          locationService.latitude.value,
                          locationService.longitude.value,
                        );

                        selectedRadiusMeters
                            .value = (locationService.radius.value * 1000)
                            .clamp(minRadiusMeters, maxRadiusMeters);

                        mapController?.animateCamera(
                          CameraUpdate.newLatLngZoom(
                            selectedPosition.value,
                            15,
                          ),
                        );

                        _updateCircleAndMarker(useSelectedStyle: true);

                        Future.delayed(const Duration(milliseconds: 800), () {
                          if (mounted) isMapLoading.value = false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Obx(
                      () => ElevatedButton.icon(
                        icon:
                            isConfirming.value
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.check, size: 20),
                        label: Text(
                          isConfirming.value ? 'Saving...' : 'Confirm',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                        ),
                        onPressed:
                            isConfirming.value
                                ? null // disable button while loading
                                : () async {
                                  isConfirming.value = true;

                                  try {
                                    final radiusInKm =
                                        selectedRadiusMeters.value / 1000;

                                    // Save location
                                    await locationService.setLocation(
                                      selectedPosition.value.latitude,
                                      selectedPosition.value.longitude,
                                      radiusInKm,
                                    );

                                    // Small delay for better UX (user sees success)
                                    await Future.delayed(
                                      const Duration(milliseconds: 800),
                                    );

                                    // Navigate back after delay
                                    await Future.delayed(
                                      const Duration(milliseconds: 400),
                                    );
                                    if (context.mounted &&
                                        ModalRoute.of(context)?.isCurrent ==
                                            true)
                                      Navigator.of(context).pop();
                                  } catch (e) {
                                    if (!mounted) return;
                                    Get.snackbar(
                                      'Error',
                                      'Failed to save location: ${e.toString()}',
                                      backgroundColor: Colors.red,
                                      colorText: Colors.white,
                                    );
                                  } finally {
                                    if (mounted) isConfirming.value = false;
                                  }
                                },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: placesController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search city, area, street...',
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  prefixIcon: Icon(Icons.search, color: AppColors.primary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 8,
                  ),
                ),
                onSubmitted: (value) => _searchLocation(value), // ← on Enter
              ),
            ),
            IconButton(
              icon: Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
              onPressed: () => _searchLocation(placesController.text),
            ),
          ],
        ),
      ),
    );
  }

  // New search method (similar to your example)
  Future<void> _searchLocation(String query) async {
    if (query.trim().isEmpty) {
      Get.snackbar('Empty', 'Please enter a location');
      return;
    }

    try {
      // Show loading
      isMapLoading.value = true;

      List<geocoding.GeoLocation> locations = await geocoding
          .locationFromAddress(query);

      if (!mounted) return;
      if (locations.isNotEmpty) {
        final loc = locations.first;
        final newPos = LatLng(loc.latitude, loc.longitude);

        selectedPosition.value = newPos;

        // Animate to new location
        mapController?.animateCamera(CameraUpdate.newLatLngZoom(newPos, 15));

        // Use selected (blue/azure) marker style after successful search
        _updateCircleAndMarker(useSelectedStyle: true);

        // Optional: clear or keep the search text
        // placesController.clear();
      } else {
        Get.snackbar('Not Found', 'No location found for "$query"');
      }
    } catch (e) {
      if (!mounted) return;
      Get.snackbar(
        'Error',
        'Failed to find location.\nTry a more specific address.',
        duration: const Duration(seconds: 4),
      );
    } finally {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) isMapLoading.value = false;
      });
    }
  }
}
