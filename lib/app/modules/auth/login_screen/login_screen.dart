import 'package:shopfinder/app/data/services/session_sign_out.dart';
import 'package:shopfinder/app/widgets/form_controller_state.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../widgets/CustomTextField.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';
import 'login_screen_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState
    extends FormControllerState<LoginScreen, LoginScreenController> {
  @override
  LoginScreenController createController() => LoginScreenController();

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.white,
        title: const Text(
          "",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.07,
          vertical:10,//height * 0.03,
        ),
        child: Form(
          key: controller.customerFormKey,
          // ← using customer form key (or create unified one)
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    "Login",
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold,fontSize: 25),),),
                SizedBox(height: 5),
                Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Column(
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                             // text: "Use the same login for both ",
                              text: "Login with registered ",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            TextSpan(
                             // text: "Customer",
                              text: "Email",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(
                              text: " and ",
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.deepOrange.shade700,//grey.shade700,
                              ),
                            ),
                            TextSpan(
                             // text: "Shopkeeper ",
                              text: "Password ",
                              style: TextStyle(
                                fontSize: 13,
                                color:Colors.blue.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                              " — or skip login and explore features using ",
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            TextSpan(
                              text: "Guest mode",
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.teal.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            TextSpan(
                              text: " (limited access)",
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),

                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                 /* child: Center(
                    child: Text(
                      "Login with registered Email and Password",
                      style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w600,letterSpacing: 0.5
                    ),),
                  ),*/
                ),
                // Email
                CustomTextField(
                  label: "Email Address",
                  hint: "Enter your email",
                  controller: controller.customerEmail,
                  // reusing customer controller
                  icon: Icons.email_outlined,
                  validator: controller.validateEmail,
                  keyboardType: TextInputType.emailAddress,
                ),

                SizedBox(height: height * 0.02),

                // Password
                Obx(
                  () => CustomTextField(
                    label: "Password",
                    hint: "Enter password",
                    controller: controller.customerPassword,
                    icon: Icons.lock_outline,
                    obscureText: controller.customerPassVisible.value,
                    suffixIcon: IconButton(
                      icon: Icon(
                        color: Colors.grey,
                        controller.customerPassVisible.value
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        controller.customerPassVisible.toggle();
                      },
                    ),
                  ),
                ),

               // SizedBox(height: height * 0.01),
                SizedBox(height: 10),

                // Remember email
                Obx(
                  () => Row(
                    children: [
                      Checkbox(
                        value: controller.customerRemember.value,
                        onChanged: (val) {
                          controller.customerRemember.value = val!;
                        },
                      ),
                      const Text("Remember me"),
                    ],
                  ),
                ),

                SizedBox(height: height * 0.02),

                // Login Button
                Obx(
                  () => SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!controller.isLoading.value) {
                          controller.login(); // false = customer mode
                        }
                      },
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
                                "Login",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                    ),
                  ),
                ),

                SizedBox(height: height * 0.03),

                // Google Sign-In Button
                SizedBox(
                  width: double.infinity,
                  height: height * 0.065,
                  child: ElevatedButton(
                    onPressed:
                        () => controller.googleLogin(false), // false = customer
                    style: ElevatedButton.styleFrom(
                      elevation: 2,
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: Colors.grey),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          "assets/icons/google.png",
                          height: height * 0.032,
                        ),
                        SizedBox(width: width * 0.03),
                        const Text(
                          "Sign in with Google",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: height * 0.02),

                // ── Register Links ──
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Main prompt text - slightly softer color
                      Text(
                        "Don't have an account yet?",
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                     // SizedBox(height: 10,),

                      //SizedBox(height: height * 0.022),

                      // Two rich tappable options side by side
                      GestureDetector(
                        onTap: () => controller.goToRegister(false),
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          child: Text(
                            "Register Here",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color:  Color(0xFF026307 ),
                              letterSpacing: 1,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                     /* Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Customer register
                          GestureDetector(
                            onTap: () => controller.goToRegister(false),
                            behavior: HitTestBehavior.opaque, // better tap area
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.blue.withOpacity(0.3),
                                  width: 1.2,
                                ),
                              ),
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: "Register\n",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    TextSpan(
                                      text: "as Customer",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          SizedBox(
                            width: width * 0.06,
                          ), // spacing between buttons
                          // Shopkeeper register
                          GestureDetector(
                            onTap: () => controller.goToRegister(true),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(
                                  0.08,
                                ), // different subtle color for shopkeeper
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.orange.withOpacity(0.3),
                                  width: 1.2,
                                ),
                              ),
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: "Register\n",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                    TextSpan(
                                      text: "as Shopkeeper",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),*/
                    ],
                  ),
                ),

                //SizedBox(height: height * 0.03),
                SizedBox(height: 10,),

                // ── Guest Login Button ──
                Center(
                  child: TextButton(
                    onPressed: ()  async {

                      if (controller.isLoading.value) return;
                      controller.isLoading.value = true;
                      final signedOut = await SessionSignOut.run();
                      if (!mounted) return;
                      controller.isLoading.value = false;
                      if (!signedOut) {
                        Get.snackbar('Sign out failed', 'Please try again.');
                        return;
                      }
                      Get.offAllNamed(AppRoutes.userBottomNavBar);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      children: [
                        Text(
                          "Continue as Guest ",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.grey.shade400,
                          ),
                        ),
                        Text(
                          "• No sign-in required",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                           // decoration: TextDecoration.underline,
                            decorationColor: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
