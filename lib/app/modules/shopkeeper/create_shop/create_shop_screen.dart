// lib/modules/shopkeeper/create_shop/create_shop_screen.dart
import 'package:easy_stepper/easy_stepper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/LocationPickerBottomSheet.dart';
import '../../../../widgets/custom_button.dart';
import '../../../../widgets/custom_input_field.dart';
import '../../../../widgets/loading_widget.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/xfile_image.dart';
import '../widgets/multi_select_category_bottom_sheet.dart';
import 'create_shop_controller.dart';

class CreateShopScreen extends StatelessWidget {
  final controller = Get.find<CreateShopController>();

  CreateShopScreen({super.key});

  final List<String> stepTitles = [
    "Basic Info",
    "Categories",
    "Location",
    "Images",
    "Timing",
  ];

  final List<IconData> stepIcons = [
    Icons.store,
    Icons.category,
    Icons.location_on,
    Icons.photo_library,
    Icons.access_time,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Get.offAndToNamed(AppRoutes.loginScreen);
            UserGlobal.instance.clear();
          },
          icon: Icon(Icons.home_outlined),
        ),
        title: const Text("Create Your Shop"),
        backgroundColor: AppColors.white,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingWidget();

        return Column(
          children: [
            // BEAUTIFUL EASY STEPPER WITH LINE TEXT
            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
              color: AppColors.white,
              child: EasyStepper(
                internalPadding: 10,
                padding: EdgeInsets.zero,
                stepRadius: 20,
                activeStep: controller.currentStep.value,
                activeStepBackgroundColor: AppColors.primary,
                activeStepTextColor: AppColors.primary,
                finishedStepBackgroundColor: AppColors.primary,
                finishedStepTextColor: AppColors.primary,
                unreachedStepBackgroundColor: Colors.grey.shade300,
                unreachedStepTextColor: Colors.grey.shade600,
                showLoadingAnimation: true,
                showScrollbar: true,
                steps: List.generate(
                  5,
                  (index) => EasyStep(
                    icon: Icon(
                      stepIcons[index],
                      size: 10,
                      color:
                          controller.currentStep.value >= index
                              ? Colors.white
                              : Colors.grey.shade600,
                    ),
                    title: stepTitles[index],
                    topTitle: false,
                  ),
                ),
                onStepReached: (index) {
                  // Allow only previous steps to be clickable
                  if (index <= controller.currentStep.value) {
                    controller.currentStep.value = index;
                  }
                },
              ),
            ),

            Divider(thickness: 0.1),
            // Step Content
            Expanded(
              child: IndexedStack(
                index: controller.currentStep.value,
                children: [
                  _buildStep1(),
                  _buildStep2(),
                  _buildStep3(),
                  _buildStep4(),
                  _buildStep5(),
                ],
              ),
            ),

            // Bottom Navigation
            // In your CreateShopScreen bottom container
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Previous Button
                  if (controller.currentStep.value > 0)
                    Expanded(
                      child: CustomButton(
                        text: "Previous",
                        onPressed: controller.previousStep,
                        backgroundColor: Colors.grey.shade200,
                        textColor: Colors.black87,
                        height: 48,
                      ),
                    ),

                  if (controller.currentStep.value > 0)
                    const SizedBox(width: 12),

                  // Next / Create Shop Button
                  Expanded(
                    child: CustomButton(
                      text:
                          controller.currentStep.value == 4
                              ? "Create Shop"
                              : "Next",
                      onPressed: controller.nextStep, // Now handles validation
                      // onPressed:
                      //     controller.currentStep.value == 4
                      //         ? controller.createShop
                      //         : controller.nextStep,
                      isLoading: controller.isLoading.value,
                      height: 48,

                      // Optional: Add icon for final step
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  // STEP 1: Basic Info
  Widget _buildStep1() => ListView(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
    children: [
      CustomInputField(
        label: "Shop Name *",
        controller: controller.shopName,
        icon: Icons.store,
      ),
      const SizedBox(height: 16),
      Obx(() {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomInputField(
              label: "Shop Phone *",
              controller: controller.shopPhone,
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
              focusNode: controller.phoneFocusNode,
              onChanged: controller.onPhoneChanged,
            ),
            if (controller.showPhoneSuggestion.value)
              _contactSuggestion(
                value: controller.registeredPhone.value,
                icon: Icons.phone_android,
                onTap: controller.useRegisteredPhone,
              ),
          ],
        );
      }),
      const SizedBox(height: 16),
      Obx(() {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomInputField(
              label: "Shop Email",
              controller: controller.shopEmail,
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              focusNode: controller.emailFocusNode,
              onChanged: controller.onEmailChanged,
            ),
            if (controller.showEmailSuggestion.value)
              _contactSuggestion(
                value: controller.registeredEmail.value,
                icon: Icons.email_outlined,
                onTap: controller.useRegisteredEmail,
              ),
          ],
        );
      }),
      const SizedBox(height: 16),
      CustomInputField(
        label: "Shop Description",
        controller: controller.shopDescription,
        icon: Icons.notes_rounded,
        maxLines: 4,
        maxLength: 350,
        keyboardType: TextInputType.multiline,
      ),
      const SizedBox(height: 6),
      Text(
        "Tell customers what you sell, what makes your shop special, and the services you provide.",
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
      ),
      const SizedBox(height: 16),
      CustomInputField(
        label: "Sub Category",
        controller: controller.subCategory,
        icon: Icons.category_outlined,
      ),
    ],
  );

  Widget _contactSuggestion({
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return TextFieldTapRegion(
      child: InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 14, right: 14),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(
              left: BorderSide(color: Colors.grey.shade300),
              right: BorderSide(color: Colors.grey.shade300),
              bottom: BorderSide(color: Colors.grey.shade300),
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(6),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
              const Icon(Icons.north_west, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  // STEP 2: Categories - Dropdown + Selected Grid Preview
  Widget _buildStep2() => Obx(() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      children: [
        // Instruction Text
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
              const SizedBox(width: 12),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10,
                    ),
                    children: [
                      const TextSpan(text: "Choose your shop categories. "),
                      TextSpan(
                        text: "You can select multiple categories ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const TextSpan(
                        text:
                            "if your shop sells products from different categories (e.g. General Store + Dairy + Bakery).\n\n",
                      ),
                      const TextSpan(
                        text:
                            "Products you add later will be linked to these categories.",
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Multi-Select Dropdown
        const Text(
          "Select Shop Categories *",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            Get.bottomSheet(
              MultiSelectCategoryBottomSheet(
                allCategories: controller.allCategories,
                selectedCategories: controller.selectedCategories,
                onToggle: controller.toggleCategory,
                onOther: () => controller.useOther.value = true,
              ),
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
              color: AppColors.white,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  controller.selectedCategories.isEmpty
                      ? "Tap to select categories"
                      : "${controller.selectedCategories.length} categories selected",
                  style: TextStyle(
                    fontSize: 14,
                    color:
                        controller.selectedCategories.isEmpty
                            ? Colors.grey.shade600
                            : AppColors.textPrimary,
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: AppColors.primary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Other — describe your shop'),
          value: controller.useOther.value,
          onChanged: (value) => controller.useOther.value = value ?? false,
        ),
        if (controller.useOther.value)
          TextField(
            controller: controller.otherName,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Shop type',
              hintText: 'e.g. Watch repair',
              helperText: 'Shown on your shop profile.',
            ),
          ),

        // Selected Categories Preview (Grid)
        if (controller.selectedCategories.isNotEmpty) ...[
          const Text(
            "Selected Categories",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
            ),
            itemCount: controller.selectedCategories.length,
            itemBuilder: (ctx, i) {
              final cat = controller.selectedCategories[i];
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.category_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cat['categoryName'],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 12,
                        overflow: TextOverflow.ellipsis,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  });

  // STEP 3: Location - Enhanced with Google Maps Picker
  Widget _buildStep3() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Instruction Box
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.lightPrimary.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: AppColors.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10,
                    ),
                    children: [
                      const TextSpan(
                        text: "Select your shop location accurately. ",
                      ),
                      TextSpan(
                        text: "Use 'Pick on Map' ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const TextSpan(
                        text:
                            "for best accuracy (recommended), or fill manually.\n\n",
                      ),
                      const TextSpan(
                        text:
                            "Your current location is auto-detected for reference.",
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Pick Location from Map Button
        SizedBox(
          width: double.infinity,
          child: CustomButton(
            text: "Pick Location on Google Map",
            onPressed: () => _openGoogleMapPicker(),
            backgroundColor: AppColors.primary,
            height: 52,
            prefixIcon: Icon(Icons.map_outlined),
          ),
        ),
        const SizedBox(height: 20),

        // Manual Address Fields
        Center(
          child: const Text(
            "-------* Or Enter Address Manually *------",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),
        const SizedBox(height: 20),

        CustomInputField(
          label: "Shop No / Building *",
          controller: controller.shopNo,
          icon: Icons.home,
        ),
        const SizedBox(height: 10),
        CustomInputField(
          label: "Street / Road *",
          controller: controller.street,
          icon: Icons.add_road,
        ),
        const SizedBox(height: 10),
        CustomInputField(
          label: "Area *",
          controller: controller.area,
          icon: Icons.location_on,
        ),
        const SizedBox(height: 10),
        CustomInputField(
          label: "City *",
          controller: controller.city,
          icon: Icons.location_city,
        ),
        const SizedBox(height: 10),
        CustomInputField(
          label: "Pincode *",
          controller: controller.pincode,
          icon: Icons.pin_drop,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 30),

        // Auto-Detected Location Info
        Obx(() {
          final lat = controller.latitude.value;
          final lng = controller.longitude.value;
          final isDefault = lat == 0.0 && lng == 0.0;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.lightPrimary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  isDefault ? Icons.location_searching : Icons.my_location,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDefault
                            ? "Detecting your location..."
                            : "Selected Location: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      if (isDefault)
                        InkWell(
                          onTap: controller.getCurrentLocation,
                          child: Text(
                            "Tap to fetch current location",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        const Text(
                          "Verified location (from map or GPS)",
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // Reusable Google Maps Location Picker Bottom Sheet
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

          // Auto-fill address fields from reverse geocoding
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

  // STEP 4: Images
  Widget _buildStep4() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text(
        "Shop Logo *",
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: controller.pickLogo,
        child: Obx(
          () => Container(
            height: 130,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border, width: 2),
              borderRadius: BorderRadius.circular(20),
              color: AppColors.white,
            ),
            child: controller.logoFile.value == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo, size: 40, color: AppColors.primary),
                      const SizedBox(height: 10),
                      const Text(
                        "Tap to add shop logo",
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                    ],
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: XFileImage(
                      file: controller.logoFile.value!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
          ),
        ),
      ),
      const SizedBox(height: 22),
      _imageSectionHeader(
        title: "Shop Banners (up to 5)",
        subtitle: "The first banner is used as the customer page cover image.",
        onAdd: controller.pickBannerImages,
      ),
      const SizedBox(height: 10),
      Obx(() => _selectedImageGrid(
            files: controller.bannerFiles,
            onRemove: controller.removeBannerImage,
            emptyText: "Add wide promotional/banner images",
            bannerMode: true,
          )),
      const SizedBox(height: 22),
      _imageSectionHeader(
        title: "Gallery Images (up to 5)",
        subtitle: "Show your shop, products, counter, interior, or services.",
        onAdd: controller.pickGalleryImages,
      ),
      const SizedBox(height: 10),
      Obx(() => _selectedImageGrid(
            files: controller.galleryFiles,
            onRemove: controller.removeGalleryImage,
            emptyText: "Gallery images are optional",
          )),
    ],
  );

  Widget _imageSectionHeader({
    required String title,
    required String subtitle,
    required VoidCallback onAdd,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ],
          ),
        ),
        IconButton(
          onPressed: onAdd,
          icon: Icon(Icons.add_photo_alternate, color: AppColors.primary, size: 28),
        ),
      ],
    );
  }

  Widget _selectedImageGrid({
    required List<dynamic> files,
    required void Function(int) onRemove,
    required String emptyText,
    bool bannerMode = false,
  }) {
    if (files.isEmpty) {
      return Container(
        height: bannerMode ? 90 : 70,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Text(emptyText, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: bannerMode ? 2 : 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: bannerMode ? 1.7 : 1.0,
      ),
      itemCount: files.length,
      itemBuilder: (ctx, i) => Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: XFileImage(file: files[i], fit: BoxFit.cover),
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => onRemove(i),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // STEP 5: Timing
  // STEP 5: Timing - With Instruction + Toggle + AM/PM Time Picker
  Widget _buildStep5() => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    children: [
      // INSTRUCTION NOTE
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
            const SizedBox(width: 12),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 10,
                  ),
                  children: [
                    const TextSpan(
                      text: "Set your shop opening & closing time.\n",
                    ),
                    TextSpan(
                      text: "Default: 9:00 AM to 10:00 PM",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const TextSpan(text: " | Sunday is "),
                    const TextSpan(
                      text: "Closed by default\n",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const TextSpan(
                      text:
                          "Tap on any day to change time. Toggle switch to close shop for the day.",
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Days List
      ...controller.weeklyTiming.keys.map((day) {
        final timing = controller.weeklyTiming[day]!;
        final isToday =
            DateTime.now().weekday ==
            (day == 'sunday'
                ? 7
                : [
                      'monday',
                      'tuesday',
                      'wednesday',
                      'thursday',
                      'friday',
                      'saturday',
                    ].indexOf(day) +
                    1);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          color: isToday ? AppColors.lightPrimary : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 0),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary.withOpacity(0.15),
              child: Text(
                day[0].toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: 18,
                ),
              ),
            ),
            title: Text(
              day.capitalizeFirst!,
              style: TextStyle(
                fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
                fontSize: 16,
              ),
            ),
            subtitle:
                timing['isClosed']
                    ? const Text(
                      "Closed All Day",
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                    : Text(
                      "${timing['openTime']} – ${timing['closeTime']}",
                      style: const TextStyle(fontSize: 14),
                    ),
            trailing: Switch(
              value: !timing['isClosed'],
              activeColor: AppColors.primary,
              onChanged: (val) {
                controller.weeklyTiming[day]!['isClosed'] = !val;
                controller.weeklyTiming.refresh();
              },
            ),
            onTap:
                timing['isClosed']
                    ? null
                    : () async {
                      // Open Time Picker
                      final open = await showTimePicker(
                        context: Get.context!,
                        initialTime: _parseTimeOfDay(timing['openTime']),
                        builder: (context, child) {
                          return Theme(
                            data: ThemeData.light().copyWith(
                              colorScheme: ColorScheme.light(
                                primary: AppColors.primary,
                              ),
                              buttonTheme: ButtonThemeData(
                                textTheme: ButtonTextTheme.primary,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (open != null) {
                        // Close Time Picker
                        final close = await showTimePicker(
                          context: Get.context!,
                          initialTime: _parseTimeOfDay(timing['closeTime']),
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.light().copyWith(
                                colorScheme: ColorScheme.light(
                                  primary: AppColors.primary,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (close != null) {
                          controller.weeklyTiming[day]!['openTime'] =
                              _formatTime(open);
                          controller.weeklyTiming[day]!['closeTime'] =
                              _formatTime(close);
                          controller.weeklyTiming.refresh();
                        }
                      }
                    },
          ),
        );
      }).toList(),
    ],
  );

  // Helper: Convert string "09:00 AM" → TimeOfDay
  TimeOfDay _parseTimeOfDay(String time) {
    final format = time.toLowerCase();
    final parts = format.replaceAll(RegExp(r'[ap]m'), '').trim().split(':');
    var hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    if (format.contains('pm') && hour != 12) hour += 12;
    if (format.contains('am') && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  // Helper: Convert TimeOfDay → "09:00 AM"
  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} $period';
  }

  Widget _registeredDetailSelector({
    required String title,
    required String value,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:
          selected
              ? AppColors.primary.withOpacity(0.08)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
            selected
                ? AppColors.primary
                : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 21,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Icon(
              selected
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color:
              selected
                  ? AppColors.primary
                  : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }
}



