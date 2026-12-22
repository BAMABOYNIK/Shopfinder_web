import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/services/geocoding/universal_geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';

import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class CustomerMapViewController extends GetxController {
  final FirestoreService firestore = FirestoreService();

  // State
  final RxBool isInitialLoading = true.obs;
  final Rx<LatLng> currentPosition = const LatLng(19.0760, 72.8777).obs;
  final RxSet<Marker> markers = <Marker>{}.obs;
  final RxSet<Circle> circles = <Circle>{}.obs;
  final Rx<GoogleMapController?> mapController = Rx<GoogleMapController?>(null);

  // Location
  final Location location = Location();
  StreamSubscription<LocationData>? locationSubscription;

  // Radius (visual only)
  final RxDouble searchRadius = 1000.0.obs;
  final double minRadius = 100.0;
  final double maxRadius = 10000.0;

  // All shops
  final RxList<ShopModel> allShops = <ShopModel>[].obs;

  // Search
  final TextEditingController searchController = TextEditingController();
  final RxString searchQuery = ''.obs;

  // Cache for marker icons (created once)
  BitmapDescriptor? _defaultShopMarker;
  BitmapDescriptor? _currentLocationMarker;
  BitmapDescriptor? _highlightedShopMarker;

  @override
  void onInit() {
    super.onInit();
    _initializeMap();
    searchController.addListener(() {
      searchQuery.value = searchController.text.trim();
    });
  }

  Future<void> _initializeMap() async {
    try {
      isInitialLoading.value = true;

      // Initialize markers asynchronously but quickly
      await _initializeMarkerIcons();
      if (isClosed) return;

      // Get location FIRST (fast)
      final hasPermission = await _handleLocationPermission();
      if (isClosed) return;
      if (!hasPermission) {
        isInitialLoading.value = false;
        return;
      }

      final locData = await location.getLocation();
      if (isClosed) return;
      currentPosition.value = LatLng(
        locData.latitude ?? 19.0760,
        locData.longitude ?? 72.8777,
      );

      // Add current location marker IMMEDIATELY
      await _addCurrentLocationMarker();
      if (isClosed) return;
      _updateRadiusCircle();

      // Map is ready - hide loading immediately!
      isInitialLoading.value = false;

      // NOW load shops in BACKGROUND (doesn't block UI)
      _loadShopsInBackground();

      // Start live location updates
      locationSubscription = location.onLocationChanged.listen((newLoc) {
        if (isClosed) return;
        if (newLoc.latitude != null && newLoc.longitude != null) {
          currentPosition.value = LatLng(newLoc.latitude!, newLoc.longitude!);
          _addCurrentLocationMarker();
          _updateRadiusCircle();
          // Update shop markers if shops are loaded
          if (allShops.isNotEmpty) {
            _addAllShopMarkers();
          }
        }
      });
    } catch (e) {
      if (isClosed) return;
      Get.snackbar("Error", "Map load failed: $e");
      isInitialLoading.value = false;
    }
  }

  // Load shops in background without blocking map display
  Future<void> _loadShopsInBackground() async {
    try {
      // Fetch shops from Firestore (this may take time but map is already showing)
      final shops = await firestore.getAllShops();
      if (isClosed) return;
      allShops.assignAll(
        shops.where((shop) => shop.isDeleted != true && shop.hasActiveRecharge),
      );

      // Add shop markers to the map
      await _addAllShopMarkers();
    } catch (e) {
      if (isClosed) return;
      print("Error loading shops: $e");
      Get.snackbar("Error", "Failed to load shops");
    }
  }

  // Initialize marker icons once (much faster!)
  Future<void> _initializeMarkerIcons() async {
    // Create default shop marker (Blue)
    _defaultShopMarker = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueAzure, // Blue color for shops
    );

    // Create highlighted shop marker (Green for inside radius)
    _highlightedShopMarker = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueGreen, // Green for shops within radius
    );

    // Current location marker (Red)
    _currentLocationMarker = BitmapDescriptor.defaultMarkerWithHue(
      BitmapDescriptor.hueRed,
    );
  }

  Future<bool> _handleLocationPermission() async {
    // On web, do not call location.hasPermission()/requestPermission().
    // location_web 6.x can throw a Permissions API TypeError in Chrome.
    // Calling getLocation() directly lets the browser handle the geolocation
    // permission prompt and avoids that broken permission-query path.
    if (kIsWeb) return true;

    bool serviceEnabled = await location.serviceEnabled();
    if (isClosed) return false;
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (isClosed) return false;
    }
    if (!serviceEnabled) return false;

    PermissionStatus permission = await location.hasPermission();
    if (isClosed) return false;
    if (permission == PermissionStatus.denied) {
      permission = await location.requestPermission();
      if (isClosed) return false;
      if (permission != PermissionStatus.granted) return false;
    }
    return true;
  }

  Future<void> _addCurrentLocationMarker() async {
    final newMarkers =
        markers.value
            .where((m) => m.markerId.value != 'current_location')
            .toSet();

    newMarkers.add(
      Marker(
        markerId: const MarkerId('current_location'),
        position: currentPosition.value,
        infoWindow: const InfoWindow(title: "You are here"),
        icon:
            _currentLocationMarker ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    );
    markers.value = newMarkers;
  }

  Future<void> _addAllShopMarkers() async {
    if (allShops.isEmpty) return;

    final newMarkers =
        markers.value
            .where((m) => m.markerId.value == 'current_location')
            .toSet();

    for (var shop in allShops) {
      if (shop.isDeleted == true || !shop.hasActiveRecharge) continue;
      final lat = shop.address?['latitude'] as double?;
      final lng = shop.address?['longitude'] as double?;

      if (lat == null || lng == null) continue;

      final shopPos = LatLng(lat, lng);
      final distance = geo.Geolocator.distanceBetween(
        currentPosition.value.latitude,
        currentPosition.value.longitude,
        shopPos.latitude,
        shopPos.longitude,
      );

      final isInsideRadius = distance <= searchRadius.value;

      // Choose marker color based on radius (Green if inside, Blue if outside)
      final markerIcon =
          isInsideRadius
              ? (_highlightedShopMarker ?? _defaultShopMarker)
              : _defaultShopMarker;

      newMarkers.add(
        Marker(
          markerId: MarkerId(shop.shopId),
          position: shopPos,
          icon: markerIcon ?? BitmapDescriptor.defaultMarker,
          alpha: isInsideRadius ? 1.0 : 0.5, // Faded outside radius
          infoWindow: InfoWindow(
            title: shop.shopName ?? "Shop",
            snippet:
                isInsideRadius
                    ? "${(distance / 1000).toStringAsFixed(1)} km away"
                    : "${(distance / 1000).toStringAsFixed(1)} km away (outside radius)",
          ),
          onTap: () => _showShopDetails(shop, distance),
        ),
      );
    }

    markers.value = newMarkers;
  }

  void _showShopDetails(ShopModel shop, double distance) {
    final bool isOpenNow = shop.isOpen ?? true;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shop Image & Name Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shop Image with loading and error handling
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                            ? CachedNetworkImage(
                              imageUrl: shop.shopLogo!,
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              placeholder:
                                  (context, url) => Center(
                                    child: SizedBox(
                                      width: 30,
                                      height: 30,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                              errorWidget:
                                  (context, url, error) => Icon(
                                    Icons.store_rounded,
                                    size: 35,
                                    color: Colors.grey[400],
                                  ),
                            )
                            : Icon(
                              Icons.store_rounded,
                              size: 35,
                              color: Colors.grey[400],
                            ),
                  ),
                ),
                const SizedBox(width: 16),

                // Shop Name & Status
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.shopName ?? "Unknown Shop",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isOpenNow
                                      ? Colors.green.shade100
                                      : Colors.red.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isOpenNow ? "Open Now" : "Closed",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color:
                                    isOpenNow
                                        ? Colors.green.shade800
                                        : Colors.red.shade800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "• ${(distance / 1000).toStringAsFixed(1)} km away",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Address Section
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Address",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shop.address?['street'] ?? 'N/A',
                        style: const TextStyle(fontSize: 14),
                      ),
                      Text(
                        "${shop.address?['area'] ?? ''}, ${shop.address?['city'] ?? ''} - ${shop.address?['pincode'] ?? ''}",
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(Get.context!).pop();
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text("Close"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey[800],
                    side: BorderSide(color: Colors.grey[300]!),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Get.back(); // Close bottom sheet
                    Get.toNamed(
                      AppRoutes.customersShopDetails,
                      arguments: {'shopId': shop.shopId},
                    );
                  },
                  icon: const Icon(Icons.visibility_rounded),
                  label: const Text("View Shop"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void _updateRadiusCircle() {
    circles.value = {
      Circle(
        circleId: const CircleId('radius'),
        center: currentPosition.value,
        radius: searchRadius.value,
        fillColor: Colors.blue.withOpacity(0.12),
        strokeColor: Colors.blue.withOpacity(0.6),
        strokeWidth: 2,
      ),
    };
  }

  Future<void> searchLocation(String query) async {
    if (query.isEmpty) return;

    try {
      final locations = await geocoding.locationFromAddress(query);
      if (locations.isNotEmpty) {
        final loc = locations.first;
        currentPosition.value = LatLng(loc.latitude, loc.longitude);
        await _addCurrentLocationMarker();
        if (isClosed) return;
        if (allShops.isNotEmpty) {
          await _addAllShopMarkers();
        }
        _updateRadiusCircle();
        mapController.value?.animateCamera(
          CameraUpdate.newLatLngZoom(currentPosition.value, 14),
        );
      } else {
        Get.snackbar("Not Found", "No location found");
      }
    } catch (e) {
      Get.snackbar("Error", "Search failed");
    }
  }

  void updateRadius(double radius) {
    searchRadius.value = radius;
    if (allShops.isNotEmpty) {
      _addAllShopMarkers(); // Re-calculate opacity and colors
    }
    _updateRadiusCircle();
  }

  String formatRadius(double meters) {
    return meters < 1000
        ? '${meters.toInt()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
  }

  void onMapCreated(GoogleMapController ctrl) {
    mapController.value = ctrl;
    ctrl.animateCamera(CameraUpdate.newLatLngZoom(currentPosition.value, 15));
  }

  @override
  void onClose() {
    locationSubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }
}
