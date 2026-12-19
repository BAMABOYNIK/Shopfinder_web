import 'package:shopfinder/app/config/app_branding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart'; // add to pubspec: flutter_rating_bar: ^4.0.1
import 'package:get/get.dart';

class RateAndReviewScreen extends StatefulWidget {
  const RateAndReviewScreen({super.key});

  @override
  State<RateAndReviewScreen> createState() => _RateAndReviewScreenState();
}

class _RateAndReviewScreenState extends State<RateAndReviewScreen> {
  double _appRating = 0.0;
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (_appRating == 0.0) {
      Get.snackbar(
        "Rating Required",
        "Please select at least 1 star to continue",
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    // Simulate API call / delay
    await Future.delayed(const Duration(seconds: 1));

    // Here you would normally:
    // 1. Send to Firestore / backend
    // 2. Or open Play Store / App Store review page

    setState(() => _isSubmitting = false);

    Get.snackbar(
      "Thank You!",
      "Your feedback helps us improve ${AppBranding.name}",
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );

    // Optional: after submit → go back or show store review prompt
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.of(context).pop(); // Or: launch store review URL
      // _launchStoreReview();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Rate & Review",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              // App icon / logo
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_mall_rounded,
                  size: 64,
                  color: Colors.blue.shade700,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                "How would you rate\n${AppBranding.name}?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "Your feedback helps us make the app better for everyone in Nagpur and beyond!",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 20),

              // Star Rating
              RatingBar.builder(
                initialRating: _appRating,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: true,
                itemCount: 5,
                itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                itemBuilder:
                    (context, _) =>
                        Icon(Icons.star_rounded, color: Colors.amber.shade700),
                onRatingUpdate: (rating) {
                  setState(() => _appRating = rating);
                },
              ),

              const SizedBox(height: 12),

              Text(
                _appRating == 0 ? "Tap to rate" : _ratingText(_appRating),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      _appRating >= 4
                          ? Colors.green.shade700
                          : Colors.grey.shade800,
                ),
              ),

              const SizedBox(height: 20),

              // Feedback Text Field
              TextField(
                controller: _feedbackController,
                maxLines: 5,
                minLines: 4,
                decoration: InputDecoration(
                  hintText:
                      "Tell us what you liked or what we can improve...\n(optional but very helpful!)",
                  hintStyle: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),

              const SizedBox(height: 20),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child:
                      _isSubmitting
                          ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                          : const Text(
                            "Submit Review",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                ),
              ),

              const SizedBox(height: 10),

              // Alternative: Rate on Store
              TextButton(
                onPressed: () {
                  // _launchStoreReview();
                  Get.snackbar(
                    "Coming soon",
                    "Store review redirect in next update",
                  );
                },
                child: Text(
                  "Prefer to rate us on ${GetPlatform.isAndroid ? "Google Play" : "App Store"}?",
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.blue.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Small privacy note
              Text(
                "Your feedback is anonymous and helps us serve you better.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  String _ratingText(double rating) {
    if (rating >= 4.5) return "Excellent!";
    if (rating >= 4.0) return "Great";
    if (rating >= 3.5) return "Good";
    if (rating >= 3.0) return "Okay";
    if (rating >= 2.0) return "Needs improvement";
    return "We're sorry to hear that";
  }

  // Optional: open store review page
  // void _launchStoreReview() {
  //   final url = GetPlatform.isAndroid
  //       ? "market://details?id=com.yourpackage.shopfinder"
  //       : "https://apps.apple.com/app/idYOUR_APP_ID?action=write-review";
  //   launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  // }
}
