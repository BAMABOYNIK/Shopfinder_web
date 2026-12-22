import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/config/app_branding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../utils/app_colors.dart';
import 'report_feedback_controller.dart';

class ReportFeedbackScreen extends GetView<ReportFeedbackController> {
  const ReportFeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Report Issue / Suggestion'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _buildIntroCard(),
            const SizedBox(height: 16),
            _buildFormCard(context),
            const SizedBox(height: 24),
            const Text(
              'Your recent reports',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _buildRecentReports(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.forum_outlined, color: Colors.white, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Help us improve ${AppBranding.name}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Report a problem you faced or suggest an idea that could make the app better.',
                  style: TextStyle(color: Colors.white, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What would you like to send?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Obx(
            () => Row(
              children: [
                Expanded(
                  child: _typeButton(
                    type: 'issue',
                    label: 'Report issue',
                    icon: Icons.bug_report_outlined,
                    selected: controller.selectedType.value == 'issue',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _typeButton(
                    type: 'suggestion',
                    label: 'Suggestion',
                    icon: Icons.lightbulb_outline,
                    selected: controller.selectedType.value == 'suggestion',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Obx(
            () => DropdownButtonFormField<String>(
              value: controller.selectedCategory.value,
              decoration: _inputDecoration(
                'Category',
                Icons.category_outlined,
              ),
              items: controller.categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) controller.selectedCategory.value = value;
              },
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller.titleController,
            maxLength: 100,
            textInputAction: TextInputAction.next,
            decoration: _inputDecoration(
              'Short title',
              Icons.title,
              hint: 'Example: Map is not loading',
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller.descriptionController,
            minLines: 5,
            maxLines: 8,
            maxLength: 1500,
            decoration: _inputDecoration(
              'Details',
              Icons.notes_outlined,
              hint: 'Tell us what happened, what you expected, or how your idea would improve the app.',
            ),
          ),
          const SizedBox(height: 4),
          _buildAttachmentPicker(context),
          const SizedBox(height: 14),
          Obx(
            () => SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: controller.isSubmitting.value
                    ? null
                    : controller.submitReport,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: controller.isSubmitting.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  controller.isSubmitting.value ? 'Submitting...' : 'Submit',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentPicker(BuildContext context) {
    return Obx(() {
      final bytes = controller.selectedAttachmentBytes.value;
      final file = controller.selectedAttachment.value;
      final isPicking = controller.isPickingAttachment.value;

      if (bytes != null && file != null) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.image_outlined, size: 19),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'Screenshot / image attached',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove image',
                    onPressed: controller.isSubmitting.value
                        ? null
                        : controller.removeAttachment,
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(
                  bytes,
                  width: double.infinity,
                  height: 190,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    alignment: Alignment.center,
                    color: Colors.grey.shade100,
                    child: const Text('Image preview unavailable'),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${file.name} • ${controller.attachmentSizeLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: controller.isSubmitting.value
                    ? null
                    : () => _showAttachmentSourceSheet(context),
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: const Text('Replace image'),
              ),
            ],
          ),
        );
      }

      return InkWell(
        onTap: isPicking || controller.isSubmitting.value
            ? null
            : () => _showAttachmentSourceSheet(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightPrimary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: isPicking
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.add_photo_alternate_outlined,
                        color: AppColors.primary,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPicking ? 'Opening images...' : 'Add screenshot or image',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Optional • helps us see the exact problem • max 8 MB',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _showAttachmentSourceSheet(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add screenshot or image',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'You can take a photo now, or choose a screenshot/photo already saved on your device.',
                  style: TextStyle(color: Colors.grey.shade600, height: 1.35),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.privacy_tip_outlined, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Before attaching, hide passwords, OTPs, card details, or other sensitive information.',
                          style: TextStyle(fontSize: 12, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take photo'),
                  subtitle: const Text('Use the camera to show the problem'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose screenshot / image'),
                  subtitle: const Text('Select from your saved photos'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source != null) {
      await controller.pickAttachment(source);
    }
  }

  Widget _typeButton({
    required String type,
    required String label,
    required IconData icon,
    required bool selected,
  }) {
    return InkWell(
      onTap: () => controller.selectType(type),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.lightPrimary : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primary : Colors.grey.shade700,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.primary : Colors.grey.shade800,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String label,
    IconData icon, {
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildRecentReports() {
    final stream = controller.userReportsStream;
    if (stream == null) {
      return _emptyMessage('Sign in to view your submitted reports.');
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return _emptyMessage('Could not load your reports right now.');
        }

        final docs = [...?snapshot.data?.docs];
        docs.sort((a, b) {
          final aTime = a.data()['createdAt'];
          final bTime = b.data()['createdAt'];
          final aMs = aTime is Timestamp ? aTime.millisecondsSinceEpoch : 0;
          final bMs = bTime is Timestamp ? bTime.millisecondsSinceEpoch : 0;
          return bMs.compareTo(aMs);
        });

        if (docs.isEmpty) {
          return _emptyMessage('No reports submitted yet.');
        }

        return Column(
          children: docs.take(10).map((doc) => _reportCard(doc.data())).toList(),
        );
      },
    );
  }

  Widget _reportCard(Map<String, dynamic> data) {
    final type = (data['type'] ?? 'issue').toString();
    final status = (data['status'] ?? 'open').toString();
    final adminNote = (data['adminNote'] ?? '').toString().trim();
    final createdAt = data['createdAt'];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                type == 'suggestion'
                    ? Icons.lightbulb_outline
                    : Icons.bug_report_outlined,
                size: 19,
                color: type == 'suggestion'
                    ? Colors.orange.shade700
                    : AppColors.primary,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  (data['title'] ?? '').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              _statusChip(status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${data['category'] ?? 'General'} • ${_formatDate(createdAt)}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          if ((data['attachmentUrl'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: StableNetworkImage(
                data['attachmentUrl'].toString(),
                width: double.infinity,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 56,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  color: Colors.grey.shade100,
                  child: const Row(
                    children: [
                      Icon(Icons.broken_image_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Attached image could not be previewed'),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (adminNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.lightPrimary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Admin response: $adminNote',
                style: const TextStyle(fontSize: 13, height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    final label = switch (status) {
      'in_review' => 'In review',
      'resolved' => 'Resolved',
      'closed' => 'Closed',
      _ => 'Open',
    };

    final color = switch (status) {
      'in_review' => Colors.orange,
      'resolved' => Colors.green,
      'closed' => Colors.grey,
      _ => AppColors.primary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _formatDate(dynamic value) {
    if (value is! Timestamp) return 'Just now';
    final date = value.toDate().toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget _emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey.shade600),
      ),
    );
  }
}
