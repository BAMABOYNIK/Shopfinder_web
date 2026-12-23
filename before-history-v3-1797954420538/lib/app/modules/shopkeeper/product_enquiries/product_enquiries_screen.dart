import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_enquiry_model.dart';
import 'product_enquiries_controller.dart';
import '../../../routes/app_routes.dart';

class ProductEnquiriesScreen extends GetView<ProductEnquiriesController> {
  const ProductEnquiriesScreen({super.key});

  static const statuses = ['all', 'new', 'contacted', 'accepted', 'unavailable', 'completed'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product enquiries'),
        actions: [

          IconButton(
            tooltip: 'Enquiry insights',
            icon: const Icon(Icons.analytics_outlined),
            onPressed: () => Get.toNamed(AppRoutes.productEnquiryAnalyticsScreen),
          ),
        ],
      ),
      /*body: Column(children: [
        SizedBox(
          height: 52,
          child: Obx(() => ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemBuilder: (_, i) {
              final value = statuses[i];
              return ChoiceChip(
                label: Text(value == 'all' ? 'All' : ProductEnquiriesController.label(value)),
                selected: controller.selectedStatus.value == value,
                onSelected: (_) => controller.selectedStatus.value = value,
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemCount: statuses.length,
          )),
        ),
       /* Expanded(
          child: Obx(() {
            controller.selectedStatus.value;
            return StreamBuilder<List<ProductEnquiryModel>>(
              stream: controller.enquiries,
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Unable to load enquiries: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final items = snapshot.data!;
                if (items.isEmpty) return const Center(child: Text('No enquiries in this section.'));
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _EnquiryCard(enquiry: items[i], controller: controller),
                );
              },
            );
          }),
        ),*/
        Expanded(
          child: Obx(() {
            final selectedStatus = controller.selectedStatus.value;

            return StreamBuilder<List<ProductEnquiryModel>>(
              stream: controller.enquiries,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load enquiries: ${snapshot.error}',
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final allItems =
                    snapshot.data ?? const <ProductEnquiryModel>[];

                final filteredItems = selectedStatus == 'all'
                    ? allItems
                    : allItems
                    .where(
                      (item) => item.status == selectedStatus,
                )
                    .toList();

                if (filteredItems.isEmpty) {
                  return const Center(
                    child: Text('No enquiries in this section.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredItems.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    return _EnquiryCard(
                      enquiry: filteredItems[index],
                      controller: controller,
                    );
                  },
                );
              },
            );
          }),
        ),
      ]),*/
      body: Obx(() {
        final selectedStatus = controller.selectedStatus.value;

        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: statuses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final value = statuses[index];

                  return ChoiceChip(
                    label: Text(
                      value == 'all'
                          ? 'All'
                          : ProductEnquiriesController.label(value),
                    ),
                    selected: selectedStatus == value,
                    onSelected: (_) {
                      controller.selectedStatus.value = value;
                    },
                  );
                },
              ),
            ),
            Expanded(
              child: StreamBuilder<List<ProductEnquiryModel>>(
                stream: controller.enquiries,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Unable to load enquiries: ${snapshot.error}',
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final allItems =
                      snapshot.data ?? const <ProductEnquiryModel>[];

                  final filteredItems = selectedStatus == 'all'
                      ? allItems
                      : allItems
                      .where(
                        (item) => item.status == selectedStatus,
                  )
                      .toList();

                  if (filteredItems.isEmpty) {
                    return const Center(
                      child: Text('No enquiries in this section.'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      return _EnquiryCard(
                        enquiry: filteredItems[index],
                        controller: controller,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({required this.enquiry, required this.controller});
  final ProductEnquiryModel enquiry;
  final ProductEnquiriesController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: enquiry.productImage ?? '', width: 58, height: 58, fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox(width: 58, height: 58, child: Icon(Icons.image_outlined)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(enquiry.productName, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Quantity: ${enquiry.quantity} • ${enquiry.fulfilmentMethod.replaceAll('_', ' ')}'),
              Text(ProductEnquiriesController.label(enquiry.status), style: const TextStyle(fontWeight: FontWeight.w600)),
            ])),
          ]),
          if (enquiry.message?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text('Customer: ${enquiry.message}'),
          ],
          if (enquiry.shopReply?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text('Your reply: ${enquiry.shopReply}', style: TextStyle(color: Colors.grey.shade700)),
          ],
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => _respond(context, 'contacted'), child: const Text('Contacted')),
            FilledButton(onPressed: () => _respond(context, 'accepted'), child: const Text('Accept')),
            OutlinedButton(onPressed: () => _respond(context, 'unavailable'), child: const Text('Unavailable')),
            if (enquiry.status == 'accepted' || enquiry.status == 'contacted')
              OutlinedButton(onPressed: () => _respond(context, 'completed'), child: const Text('Complete')),
          ]),
        ]),
      ),
    );
  }

  Future<void> _respond(BuildContext context, String status) async {
    final text = TextEditingController(text: enquiry.shopReply ?? '');
    final reply = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${ProductEnquiriesController.label(status)} enquiry'),
        content: TextField(controller: text, maxLines: 3, decoration: const InputDecoration(labelText: 'Message to customer (optional)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, text.text), child: const Text('Update')),
        ],
      ),
    );
    if (reply == null) return;
    try {
      await controller.updateStatus(enquiry, status, reply: reply);
      Get.snackbar('Updated', 'Customer has been notified.');
    } catch (e) {
      Get.snackbar('Unable to update', e.toString());
    }
  }
}
