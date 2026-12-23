import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/CustomTextField.dart';
import '../../../utils/app_colors.dart';
import 'user_registration_controller.dart';

class UserRegistrationPage extends GetView<UserRegistrationController> {
  const UserRegistrationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments ?? {};
    final bool isShopkeeper = args["isShopkeeper"] ?? false;
    final String? refCodeFromLink = args["ref_code"];
    final bool isReferralFromLink =
        refCodeFromLink != null && refCodeFromLink.isNotEmpty;

    // Set initial referral code from deep link (if any)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || controller.isClosed) return;
      if (refCodeFromLink != null && refCodeFromLink.isNotEmpty) {
        controller.setInitialReferralCode(refCodeFromLink);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary),
          onPressed: () => Get.back(),),
        title: const Text(
          "Create Account",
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
           /* Center(
              child: Text(
                isShopkeeper
                    ? "Create your Shopkeeper Account"
                    : "Create your Customer Account",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),

            Center(
              child: Text(
                isShopkeeper
                    ? "Fill in your personal details to continue"
                    : "Fill in your details to get started",
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            const SizedBox(height: 20),*/

            // Shopkeeper Note
            if (isShopkeeper)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Note:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      "Kindly complete your personal information for verification purposes. "
                      "Your shop details will be collected on the following page.",
                      style: TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
            // ==================== REFERRAL SECTION (Direct in Page) ====================
            const Text(
              "Referral Code (Optional)",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            // Referral Code Input
            /*  CustomTextField(
              label: "",
              hint: "Enter 8 character referral code",
              controller: controller.referralController,
              icon: Icons.person_add_alt_1_outlined,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                LengthLimitingTextInputFormatter(8),
              ],
              onChanged: controller.onReferralCodeChanged,
            ),*/
            CustomTextField(
              label: "",
              hint: "Enter 8 character referral code",
              controller: controller.referralController,
              icon: Icons.person_add_alt_1_outlined,

              // 🔒 If referral came from link, user cannot modify it
              readOnly: isReferralFromLink,

              inputFormatters: [
            //    FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                LengthLimitingTextInputFormatter(8),
                TextInputFormatter.withFunction((oldValue, newValue) =>
                  newValue.copyWith(text: newValue.text.toUpperCase())),
              ],

              // Only allow manual referral validation when
              // referral was NOT supplied by the link
              onChanged: isReferralFromLink
                  ? null
                  : controller.onReferralCodeChanged,
            ),


            const SizedBox(height: 10),

            // Referral Status UI (Live)
            Obx(() => controller.referralStatusWidget()),

            const SizedBox(height: 30),
            // ==================== GOOGLE SIGN-UP BUTTON ====================
            Obx(
                  () => SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed:
                  controller.isGoogleLoading.value
                      ? null
                      : () => controller.signUpWithGoogle(isShopkeeper),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: const BorderSide(color: Colors.grey),
                  ),
                  child:
                  controller.isGoogleLoading.value
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        "assets/icons/google.png",
                        height: 24,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        "Sign up with Google",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

           const SizedBox(height: 20),
            const Row(
              children: [
                Expanded(
                  child: Divider(
                    thickness: 1,
                    color: Colors.grey,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    "OR",
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    thickness: 1,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Center(
              child: const Text(
                "Register with another email ",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 5),


            // Form Fields
            CustomTextField(
              label: "Full Name",
              hint: "Enter your full name",
              controller: controller.fullName,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 12),

            CustomTextField(
              label: "Email Address",
              hint: "Enter your email",
              controller: controller.email,
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),

            Obx(
              () => CustomTextField(
                label: "Date of Birth",
                hint:
                    controller.dob.value.isEmpty
                        ? "Select your DOB"
                        : controller.dob.value,
                controller: controller.dobController,
                icon: Icons.calendar_today,
                readOnly: true,
                onTap: () => controller.pickDOB(context),
              ),
            ),
            const SizedBox(height: 12),

            CustomTextField(
              label: "Mobile Number (Optional)",
              hint: "Enter 10-digit number",
              controller: controller.phone,
              icon: Icons.phone_android,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              prefixText: "+91 ",
            ),
            const SizedBox(height: 12),

            Obx(
              () => CustomTextField(
                label: "Password",
                hint: "Enter strong password",
                controller: controller.password,
                icon: Icons.lock_outline,
                obscureText: !controller.showPassword.value,
                suffixIcon: IconButton(
                  icon: Icon(
                    controller.showPassword.value
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: controller.togglePassword,
                ),
              ),
            ),
            const SizedBox(height: 12),

            Obx(
              () => CustomTextField(
                label: "Confirm Password",
                hint: "Re-enter password",
                controller: controller.confirmPassword,
                icon: Icons.lock_outline,
                obscureText: !controller.showConfirmPassword.value,
                suffixIcon: IconButton(
                  icon: Icon(
                    controller.showConfirmPassword.value
                        ? Icons.visibility
                        : Icons.visibility_off,
                  ),
                  onPressed: controller.toggleConfirmPassword,
                ),
              ),
            ),

            const SizedBox(height: 25),



            // Register Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed:
                      controller.isLoading.value
                          ? null
                          : () => controller.registerWithEmailPassword(
                            isShopkeeper,
                          ),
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
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                          : const Text(
                            "Register",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                ),
              ),
            ),
            const SizedBox(height: 20),


            const SizedBox(height: 16),

            // Already have account?
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Already have an account? ",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                GestureDetector(
                  onTap: () {
                    if (Get.previousRoute == AppRoutes.loginScreen &&
                        Navigator.of(context).canPop()) {
                      Get.back();
                    } else {
                      // After a referral install, registration is the root.
                      Get.offAllNamed(AppRoutes.loginScreen);
                    }
                  },
                  child: const Text(
                    "Login",
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
