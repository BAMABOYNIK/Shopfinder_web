// lib/customer_widgets/loading_widget.dart
import 'package:flutter/material.dart';

import '../app/utils/app_colors.dart';

class LoadingWidget extends StatelessWidget {
  final String? message;
  final double size;

  const LoadingWidget({Key? key, this.message, this.size = 60})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated Circular Progress with Primary Color
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              strokeWidth: 5,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              backgroundColor: AppColors.lightPrimary,
            ),
          ),
          const SizedBox(height: 24),

          // Optional Message
          if (message != null)
            Text(
              message!,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            )
          else
            const Text(
              "Please wait...",
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
