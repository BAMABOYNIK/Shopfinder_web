import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../widgets/CustomTextField.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/xfile_image.dart';
import 'user_profile_update_controller.dart'; // adjust path

class UserProfileUpdateScreen extends StatelessWidget {
  const UserProfileUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<UserProfileUpdateController>();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,

        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          "Update Profile",
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
        child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              // Profile Picture
              GestureDetector(
                onTap: controller.showImagePickerBottomSheet,
                child: Obx(() {
                  final hasLocalImage = controller.profileImagePath.isNotEmpty;
                  final hasUrl = controller.profileImageUrl.isNotEmpty;

                  return Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey.shade200,
                        child: CircleAvatar(
                          radius: 58,
                          backgroundColor: Colors.grey.shade100,
                          child: hasLocalImage
                              ? ClipOval(
                                  child: XFileImage.fromPath(
                                    path: controller.profileImagePath.value,
                                    width: 116,
                                    height: 116,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : (hasUrl
                                  ? ClipOval(
                                      child: CachedNetworkImage(
                                        imageUrl: controller.profileImageUrl.value,
                                        width: 116,
                                        height: 116,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person,
                                      size: 60,
                                      color: Colors.grey,
                                    )),
                        ),
                      ),
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),

              const SizedBox(height: 32),

              // Full Name
              CustomTextField(
                label: "Full Name",
                hint: "Enter your full name",
                controller: controller.fullNameController,
                icon: Icons.person_outline,
                validator: (v) => v?.trim().isEmpty ?? true ? "Required" : null,
              ),

              const SizedBox(height: 10),
              CustomTextField(
                label: "Date of Birth",

                controller: controller.dobController,
                icon: Icons.calendar_today,
                readOnly: true,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.edit_calendar),
                  onPressed: () => controller.selectDate(context),
                ),
                validator: (v) => v?.isEmpty ?? true ? "Required" : null,
                hint:
                    controller.dobController.value.toString().isEmpty
                        ? "Select your DOB"
                        : controller.dobController.value.toString(),
              ),

              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Address",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 10),
              CustomTextField(
                label: "House No / Flat No",
                hint: "Enter your house no / flat no",
                controller: controller.houseNoController,
                icon: Icons.home_outlined,
              ),

              const SizedBox(height: 10),
              CustomTextField(
                label: "Area / Locality",
                hint: "Enter your area / locality",
                controller: controller.areaController,
                icon: Icons.home_outlined,
              ),

              const SizedBox(height: 10),
              CustomTextField(
                label: "Street / Road Name",
                hint: "Enter your street / road name",
                controller: controller.streetController,
                icon: Icons.home_outlined,
              ),

              const SizedBox(height: 10),
              CustomTextField(
                label: "City",
                hint: "Enter your city",
                controller: controller.cityController,
                icon: Icons.home_outlined,
              ),

              const SizedBox(height: 10),
              CustomTextField(
                label: "Pincode",
                hint: "Enter 6-digit pincode",
                controller: controller.pincodeController,
                icon: Icons.numbers,
                keyboardType: TextInputType.number,
                maxLength: 6,
              ),
              const SizedBox(height: 20),

              Obx(
                () => SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed:
                        () =>
                            controller.isLoading.value
                                ? null
                                : controller.updateProfile(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 3,
                    ),
                    child:
                        controller.isLoading.value
                            ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.8,
                              ),
                            )
                            : const Text(
                              "Update",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
