import 'package:shopfinder/app/widgets/shop_unavailable.dart';
import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_location/shop_location_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_location/shop_location_controller.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/LocationPickerBottomSheet.dart';
import '../../../../widgets/custom_button.dart';
import '../../../../widgets/custom_input_field.dart';
import '../../../../widgets/loading_widget.dart';

class ShopLocationScreen extends StatelessWidget {
  final controller = Get.find<ShopLocationController>();

  ShopLocationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Update Shop Location"),
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingWidget();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Instruction Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightPrimary.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 10,
                        ),
                        children: [
                          const TextSpan(
                            text: "Update your shop location accurately. \n",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(
                            text: "Use 'Pick on Map'",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          const TextSpan(
                            text: "for best accuracy (recommended).\n\n",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          const TextSpan(
                            text: "You can also edit address fields manually.",
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Pick Location from Map Button
            SizedBox(
              width: double.infinity,
              child: CustomButton(
                text: "Pick Location on Google Map",
                onPressed: () => _openGoogleMapPicker(),
                backgroundColor: AppColors.primary,
                height: 52,
                prefixIcon: const Icon(Icons.map_outlined),
              ),
            ),
            const SizedBox(height: 30),

            // Manual Address Fields
            Center(
              child: Text(
                "— Or Edit Address Manually —",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            const SizedBox(height: 20),

            CustomInputField(
              label: "Shop No / Building *",
              controller: controller.shopNo,
              icon: Icons.home,
            ),
            const SizedBox(height: 16),
            CustomInputField(
              label: "Street / Road *",
              controller: controller.street,
              icon: Icons.add_road,
            ),
            const SizedBox(height: 16),
            CustomInputField(
              label: "Area *",
              controller: controller.area,
              icon: Icons.location_on,
            ),
            const SizedBox(height: 16),
            CustomInputField(
              label: "City *",
              controller: controller.city,
              icon: Icons.location_city,
            ),
            const SizedBox(height: 16),
            CustomInputField(
              label: "Pincode *",
              controller: controller.pincode,
              icon: Icons.pin_drop,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 30),

            // Current Location Info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightPrimary,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    controller.latitude.value == 0.0
                        ? Icons.location_searching
                        : Icons.my_location,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      controller.latitude.value == 0.0
                          ? "Location not set yet"
                          : "Current Location: ${controller.latitude.value.toStringAsFixed(4)}, ${controller.longitude.value.toStringAsFixed(4)}",
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
      bottomNavigationBar: Obx(
        () => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
            ],
          ),
          child: CustomButton(
            text: "Save Location",
            onPressed:
                controller.isLoading.value ? null : controller.updateLocation,
            isLoading: controller.isLoading.value,
            height: 48,
          ),
        ),
      ),
    );
  }

  void _openGoogleMapPicker() {
    Get.bottomSheet(
      LocationPickerBottomSheet(
        initialLat:
            controller.latitude.value != 0.0 ? controller.latitude.value : null,
        initialLng:
            controller.longitude.value != 0.0
                ? controller.longitude.value
                : null,
        onLocationSelected: (lat, lng, addressComponents) {
          if (controller.isClosed) return;
          controller.latitude.value = lat;
          controller.longitude.value = lng;

          // Auto-fill fields
          controller.shopNo.text =
              addressComponents['street_number'] ?? controller.shopNo.text;
          controller.street.text =
              addressComponents['route'] ?? controller.street.text;
          controller.area.text =
              addressComponents['sublocality'] ??
              addressComponents['neighborhood'] ??
              controller.area.text;
          controller.city.text =
              addressComponents['locality'] ??
              addressComponents['administrative_area_level_2'] ??
              controller.city.text;
          controller.pincode.text =
              addressComponents['postal_code'] ?? controller.pincode.text;
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}
