// lib/widgets/multi_select_category_bottom_sheet.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/custom_button.dart';

class MultiSelectCategoryBottomSheet extends StatelessWidget {
  final List<Map<String, dynamic>> allCategories;
  final RxList<Map<String, dynamic>> selectedCategories;
  final Function(Map<String, dynamic>) onToggle;

  const MultiSelectCategoryBottomSheet({
    super.key,
    required this.allCategories,
    required this.selectedCategories,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Get.height * 0.70,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 50,
            height: 5,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            "Select Categories",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),

          Expanded(
            child:
                allCategories.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : Obx(() {
                      // We access .length here → helps Obx track the list better
                      final _ =
                          selectedCategories
                              .length; // ← trick to force dependency

                      return ListView.builder(
                        itemCount: allCategories.length,
                        itemBuilder: (context, index) {
                          final cat = allCategories[index];
                          final isSelected = selectedCategories.any(
                            (c) => c['categoryId'] == cat['categoryId'],
                          );

                          return ListTile(
                            leading: Icon(
                              Icons.storefront,
                              color:
                                  isSelected ? AppColors.primary : Colors.grey,
                            ),
                            title: Text(
                              cat['categoryName'] ?? 'Unknown',
                              style: const TextStyle(fontSize: 16),
                            ),
                            trailing: Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color:
                                  isSelected ? AppColors.primary : Colors.grey,
                            ),
                            onTap: () {
                              onToggle(cat);

                              // Very important in bottom sheets → forces notification
                              selectedCategories.refresh();
                            },
                          );
                        },
                      );
                    }),
          ),

          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: CustomButton(
              text: "Done",
              onPressed: () => Get.back(),
              height: 52,
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
