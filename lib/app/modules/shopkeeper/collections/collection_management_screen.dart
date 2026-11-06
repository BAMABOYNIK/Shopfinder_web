import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/shop_collection_model.dart';
import '../../../utils/app_colors.dart';
import 'collection_management_controller.dart';
import 'widgets/collection_circle_item.dart';

class CollectionManagementScreen extends GetView<CollectionManagementController> {
  const CollectionManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Collections'),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.errorMessage.value.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                controller.errorMessage.value,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final root = controller.selectedRootCollection;
        final sub = controller.selectedSubCollection;
        final third = controller.selectedThirdCollection;

        return Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 30),
              children: [
                _InfoCard(),
                const SizedBox(height: 16),
                _LevelHeader(
                  title: 'Main collections',
                  subtitle: '',
                  selected: root,
                  addLabel: 'Create',
                  onAdd: controller.createRootCollection,
                  onRename: root == null
                      ? null
                      : () => controller.renameCollection(root),
                  onDelete: root == null
                      ? null
                      : () => controller.deleteCollection(root),
                ),
                _CollectionStrip(
                  items: controller.rootCollections,
                  selectedId: controller.selectedRootCollectionId.value,
                  size: 56,
                  includeAll: true,
                  onAll: () => controller.selectRootCollection(null),
                  onSelect: (item) =>
                      controller.selectRootCollection(item.collectionId),
                  onLongPress: (item) => _showActions(context, item),
                ),
                if (root != null) ...[
                  const SizedBox(height: 14),
                  _LevelHeader(
                    title: root.name,
                    subtitle: '',
                    selected: sub,
                    addLabel: 'Add child',
                    onAdd: () => controller.createSubCollection(root),
                    onRename: sub == null
                        ? null
                        : () => controller.renameCollection(sub),
                    onDelete: sub == null
                        ? null
                        : () => controller.deleteCollection(sub),
                  ),
                  _CollectionStrip(
                    items: controller.selectedRootChildren,
                    selectedId: controller.selectedSubCollectionId.value,
                    size: 50,
                    onSelect: (item) =>
                        controller.selectSubCollection(item.collectionId),
                    onLongPress: (item) => _showActions(context, item),
                  ),
                ],
                if (sub != null) ...[
                  const SizedBox(height: 14),
                  _LevelHeader(
                    title: sub.name,
                    subtitle: '',
                    selected: third,
                    addLabel: 'Add child',
                    onAdd: () => controller.createSubCollection(sub),
                    onRename: third == null
                        ? null
                        : () => controller.renameCollection(third),
                    onDelete: third == null
                        ? null
                        : () => controller.deleteCollection(third),
                  ),
                  _CollectionStrip(
                    items: controller.selectedSubChildren,
                    selectedId: controller.selectedThirdCollectionId.value,
                    size: 46,
                    onSelect: (item) =>
                        controller.selectThirdCollection(item.collectionId),
                    onLongPress: (item) => _showActions(context, item),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Create only the collection structure your shop needs. '
                          'Products can stay in the single main All view and be '
                          'assigned to a collection later.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (controller.isSaving.value)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withOpacity(.08),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        );
      }),
    );
  }

  void _showActions(BuildContext context, ShopCollectionModel item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Rename ${item.name}'),
              onTap: () {
                Navigator.pop(context);
                controller.renameCollection(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text('Delete ${item.name}'),
              onTap: () {
                Navigator.pop(context);
                controller.deleteCollection(item);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.account_tree_outlined, color: AppColors.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Start with an empty collection structure and organize collections '
              'inside other collections only as your shop needs them. Tap a circle to enter it. '
              'Create new collections using the Add buttons in this Settings '
              'screen, and long press a collection to rename or delete it.',
              style: TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  const _LevelHeader({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.addLabel,
    required this.onAdd,
    this.onRename,
    this.onDelete,
  });

  final String title;
  final String subtitle;
  final ShopCollectionModel? selected;
  final String addLabel;
  final VoidCallback onAdd;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800)),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: Text(addLabel),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            visualDensity: VisualDensity.compact,
          ),
        ),
        if (selected != null)
          PopupMenuButton<String>(
            tooltip: 'Collection actions',
            onSelected: (value) {
              if (value == 'rename') onRename?.call();
              if (value == 'delete') onDelete?.call();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text('Rename')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
      ],
    );
  }
}

class _CollectionStrip extends StatelessWidget {
  const _CollectionStrip({
    required this.items,
    required this.selectedId,
    required this.size,
    required this.onSelect,
    required this.onLongPress,
    this.includeAll = false,
    this.onAll,
  });

  final List<ShopCollectionModel> items;
  final String selectedId;
  final double size;
  final ValueChanged<ShopCollectionModel> onSelect;
  final ValueChanged<ShopCollectionModel> onLongPress;
  final bool includeAll;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final leadingCount = includeAll ? 1 : 0;
    return SizedBox(
      height: size + 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length + leadingCount,
        separatorBuilder: (_, __) => const SizedBox(width: 2),
        itemBuilder: (_, index) {
          if (includeAll && index == 0) {
            return CollectionCircleItem(
              label: 'All',
              icon: Icons.apps_rounded,
              selected: selectedId.isEmpty,
              onTap: onAll ?? () {},
              size: size,
            );
          }

          final item = items[index - leadingCount];
          return CollectionCircleItem(
            label: item.name,
            selected: selectedId == item.collectionId,
            onTap: () => onSelect(item),
            onLongPress: () => onLongPress(item),
            size: size,
          );
        },
      ),
    );
  }
}
