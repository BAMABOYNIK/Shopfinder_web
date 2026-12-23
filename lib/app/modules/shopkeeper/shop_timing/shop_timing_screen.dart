import 'package:shopfinder/app/widgets/shop_unavailable.dart';
import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_timing/shop_timing_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/custom_button.dart';
import '../../../../widgets/loading_widget.dart';
import 'shop_timing_controller.dart';

class ShopTimingScreen extends StatelessWidget {
  final controller = Get.find<ShopTimingController>();
  final List<String> days = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  ShopTimingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Update Shop Timings"),
        backgroundColor: AppColors.white,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingWidget();
        return _buildTimingList();
      }),
      bottomNavigationBar: Obx(
        // ← ADD Obx HERE
        () => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
            ],
          ),
          child: CustomButton(
            text: "Save Changes",
            onPressed:
                controller.isLoading.value
                    ? null
                    : controller
                        .updateTimings, // Optional: disable when loading
            isLoading: controller.isLoading.value,
            height: 48,
          ),
        ),
      ),
    );
  }

  // Timing List - Same as Step 5 UI
  Widget _buildTimingList() => ListView(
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
                      text:
                          "You have updated your shop's opening and closing timings.\n",
                      style: TextStyle(fontWeight: FontWeight.w600),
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
                          "Tap on any day to change the time. Toggle the switch to close the shop for that day.",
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
      ...days.map((day) {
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
      }),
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
}
