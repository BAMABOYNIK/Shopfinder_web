// lib/widgets/multi_select_category_bottom_sheet.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/custom_button.dart';

class MultiSelectCategoryBottomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> allCategories;
  final RxList<Map<String, dynamic>> selectedCategories;
  final VoidCallback? onOther;
  final Function(Map<String, dynamic>) onToggle;

  const MultiSelectCategoryBottomSheet({
    super.key,
    required this.allCategories,
    required this.selectedCategories,
    required this.onToggle,
    this.onOther,
  });

  @override
  State<MultiSelectCategoryBottomSheet> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<MultiSelectCategoryBottomSheet> {
  String query = '';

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

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search categories',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: Obx(() {
              final selected = widget.selectedCategories.toList();
              final matches = widget.allCategories.where((cat) =>
                  (cat['categoryName'] ?? '').toString().toLowerCase().contains(query)).toList();
              if (matches.isEmpty) return const Center(child: Text('No matching categories'));
              return ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final cat = matches[index];
                  final isSelected = selected.any((c) => c['categoryId'] == cat['categoryId']);
                  return ListTile(
                    leading: const Icon(Icons.storefront),
                    title: Text(cat['categoryName'] ?? 'Unknown'),
                    trailing: Icon(
                      isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: isSelected ? AppColors.primary : Colors.grey,
                    ),
                    onTap: () => widget.onToggle(cat),
                  );
                },
              );
            }),
          ),
          if (widget.onOther != null)
            TextButton(
              onPressed: () {
                Get.back();
                widget.onOther!();
              },
              child: const Text('Other — describe your shop'),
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
