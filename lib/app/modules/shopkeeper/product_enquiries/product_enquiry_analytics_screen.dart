import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_enquiry_model.dart';
import 'product_enquiry_analytics_controller.dart';

class ProductEnquiryAnalyticsScreen extends GetView<ProductEnquiryAnalyticsController> {
  const ProductEnquiryAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enquiry insights')),
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: Obx(() => ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  scrollDirection: Axis.horizontal,
                  children: [7, 30, 90, 0].map((days) {
                    final label = days == 0 ? 'All time' : '$days days';
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: controller.selectedRangeDays.value == days,
                        onSelected: (_) => controller.selectedRangeDays.value = days,
                      ),
                    );
                  }).toList(),
                )),
          ),
          Expanded(
            child: Obx(() {
              controller.selectedRangeDays.value;
              return StreamBuilder<List<ProductEnquiryModel>>(
                stream: controller.enquiries,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Unable to load insights: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final analytics = controller.buildAnalytics(snapshot.data!);
                  return RefreshIndicator(
                    onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 250)),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      children: [
                        _MetricGrid(analytics: analytics),
                        const SizedBox(height: 16),
                        _SectionCard(
                          title: 'Conversion funnel',
                          child: Column(children: [
                            _ProgressRow(label: 'Responded', value: analytics.responded, total: analytics.total),
                            _ProgressRow(label: 'Accepted', value: analytics.accepted, total: analytics.total),
                            _ProgressRow(label: 'Completed', value: analytics.completed, total: analytics.total),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          title: 'Enquiry status',
                          child: _Breakdown(data: analytics.statusCounts),
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          title: 'Fulfilment preference',
                          child: _Breakdown(data: analytics.fulfilmentCounts),
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          title: 'Most requested products',
                          child: analytics.topProducts.isEmpty
                              ? const Text('No product demand data yet.')
                              : Column(
                                  children: analytics.topProducts
                                      .map((entry) => ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: const Icon(Icons.inventory_2_outlined),
                                            title: Text(entry.key, maxLines: 1, overflow: TextOverflow.ellipsis),
                                            trailing: Text('${entry.value} enquiries'),
                                          ))
                                      .toList(),
                                ),
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          title: 'How to improve',
                          child: Text(_recommendation(analytics)),
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  String _recommendation(EnquiryAnalytics data) {
    if (data.total == 0) return 'Share more products and keep stock information updated to start receiving enquiries.';
    if (data.responseRate < .7) return 'Several enquiries are still unanswered. Faster responses can improve customer trust and acceptance.';
    if (data.acceptanceRate < .4) return 'Acceptance is low. Review prices, stock availability, delivery options, and product descriptions.';
    if (data.completionRate < .3) return 'Many accepted enquiries are not marked completed. Follow up with customers and close finished requests.';
    return 'Your enquiry workflow is healthy. Keep response times low and promote your most requested products.';
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.analytics});
  final EnquiryAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final response = analytics.averageResponseMinutes == null
        ? '—'
        : analytics.averageResponseMinutes! < 60
            ? '${analytics.averageResponseMinutes!.round()} min'
            : '${(analytics.averageResponseMinutes! / 60).toStringAsFixed(1)} hr';
    final items = <(String, String, IconData)>[
      ('Total', '${analytics.total}', Icons.forum_outlined),
      ('New', '${analytics.newCount}', Icons.mark_chat_unread_outlined),
      ('Response rate', '${(analytics.responseRate * 100).round()}%', Icons.speed_outlined),
      ('Avg. response', response, Icons.schedule_outlined),
      ('Accepted', '${analytics.accepted}', Icons.check_circle_outline),
      ('Completed', '${analytics.completed}', Icons.task_alt_outlined),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.7,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(item.$3, size: 20),
              const Spacer(),
              Text(item.$2, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text(item.$1, style: TextStyle(color: Colors.grey.shade700)),
            ]),
          ),
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            child,
          ]),
        ),
      );
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.label, required this.value, required this.total});
  final String label;
  final int value;
  final int total;
  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : value / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(label)), Text('$value / $total')]),
        const SizedBox(height: 5),
        LinearProgressIndicator(value: ratio.clamp(0, 1)),
      ]),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.data});
  final Map<String, int> data;
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Text('No data yet.');
    final entries = data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = entries.first.value;
    return Column(
      children: entries.map((entry) {
        final label = entry.key.replaceAll('_', ' ').capitalizeFirst ?? entry.key;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            SizedBox(width: 105, child: Text(label, overflow: TextOverflow.ellipsis)),
            Expanded(child: LinearProgressIndicator(value: maxValue == 0 ? 0 : entry.value / maxValue)),
            const SizedBox(width: 10),
            Text('${entry.value}'),
          ]),
        );
      }).toList(),
    );
  }
}
