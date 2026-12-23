import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/widgets/shop_unavailable.dart';
import 'package:shopfinder/app/utils/document_id.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/xfile_image.dart';

import '../../../widgets/insight_gallery.dart';
import 'shop_insight_controller.dart';

class ShopInsightScreen extends StatelessWidget {
  ShopInsightScreen({super.key});

  final controller = Get.find<ShopInsightController>();

  @override
  Widget build(BuildContext context) {
    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          Obx(
            () => TextButton(
              onPressed: controller.isSaving.value ? null : controller.save,
              child: controller.isSaving.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
          children: [
            Text(
              'Show customers what it feels like inside your place.',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add HD photos of rooms, interiors, seating, ambience, facilities, counters, displays, or other views customers should see before visiting.',
              style: TextStyle(color: Colors.grey.shade700, height: 1.45),
            ),
            const SizedBox(height: 18),
            _PlanCard(controller: controller),
            const SizedBox(height: 18),
            _CardDisplayChoice(controller: controller),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Insight photos',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  onPressed: controller.canAdd ? controller.pickInsights : null,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (controller.totalCount == 0)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 22),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Icon(Icons.photo_library_outlined, size: 45, color: Colors.grey.shade500),
                    const SizedBox(height: 12),
                    const Text('No Insight photos yet', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(
                      controller.hasInsightAccess
                          ? 'You can add up to ${controller.insightLimit.value} photos with your current package.'
                          : 'Your current package does not include Insight photos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.22,
                ),
                itemCount: controller.totalCount,
                itemBuilder: (context, index) {
                  final isRemote = index < controller.currentUrls.length;
                  final remoteIndex = index;
                  final pendingIndex = index - controller.currentUrls.length;

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        InkWell(
                          onTap: () {
                            if (isRemote) {
                              openInsightViewer(
                                context,
                                controller.currentUrls,
                                initialIndex: remoteIndex,
                              );
                            } else {
                              _openLocalPreview(
                                context,
                                controller.pendingFiles[pendingIndex].path,
                              );
                            }
                          },
                          child: isRemote
                              ? StableNetworkImage(
                                  controller.currentUrls[remoteIndex],
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.broken_image_outlined),
                                  ),
                                )
                              : XFileImage(
                                  file: controller.pendingFiles[pendingIndex],
                                  fit: BoxFit.cover,
                                ),
                        ),
                        Positioned(
                          right: 6,
                          top: 6,
                          child: IconButton(
                            tooltip: 'Remove',
                            onPressed: () => isRemote
                                ? controller.removeRemote(remoteIndex)
                                : controller.removePending(pendingIndex),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withOpacity(.58),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.close_rounded, size: 19),
                          ),
                        ),
                        Positioned(
                          left: 7,
                          bottom: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(.58),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isRemote ? 'Saved' : 'New',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: controller.isSaving.value ? null : controller.save,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(controller.isSaving.value ? 'Saving…' : 'Save Insights'),
              ),
            ),
          ],
        );
      }),
    );
  }

  void _openLocalPreview(BuildContext context, String path) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: XFileImage.fromPath(path: path, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final ShopInsightController controller;

  const _PlanCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final limit = controller.insightLimit.value;
      final used = controller.totalCount;
      final access = controller.hasInsightAccess;
      return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: access ? const Color(0xFFF0F8FF) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(access ? Icons.workspace_premium_outlined : Icons.lock_outline_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  access ? '$used / $limit photos used' : 'Insight not included',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  access
                      ? '${controller.remainingSlots} photo slot(s) remaining in your current package.'
                      : 'Choose a package with an “Insight” photo allowance to add photos.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    });
  }
}

class _CardDisplayChoice extends StatelessWidget {
  final ShopInsightController controller;

  const _CardDisplayChoice({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Shop card content', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(
            'Choose what customers see beneath your banners on the main shop card.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'products',
                icon: Icon(Icons.shopping_bag_outlined),
                label: Text('Products'),
              ),
              ButtonSegment(
                value: 'insights',
                icon: Icon(Icons.photo_library_outlined),
                label: Text('Insights'),
              ),
            ],
            selected: {controller.cardContentMode.value},
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) controller.cardContentMode.value = selection.first;
            },
          ),
        ],
      ),
    ));
  }
}
