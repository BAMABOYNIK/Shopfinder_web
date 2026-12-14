import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/shop_category_request.dart';
import '../../../data/services/firestore_service.dart';

typedef ShopDocument = QueryDocumentSnapshot<Map<String, dynamic>>;

class CategoryRequestsTile extends StatelessWidget {
  const CategoryRequestsTile({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<IdTokenResult>(
    future: FirebaseAuth.instance.currentUser?.getIdTokenResult(),
    builder: (context, snapshot) {
      if (snapshot.data?.claims?['admin'] != true) return const SizedBox.shrink();
      return ListTile(
        leading: const Icon(Icons.category_outlined),
        title: const Text('Category requests'),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const CategoryRequestsScreen(),
        )),
      );
    },
  );
}

String _suggestion(Map<String, dynamic> data, String shopId) {
  for (final category in (data['shopCategories'] as List? ?? []).whereType<Map>()) {
    if (category['categoryId'] == 'LOCAL_$shopId') {
      return category['categoryName']?.toString() ?? '';
    }
  }
  return '';
}

class CategoryRequestsScreen extends StatefulWidget {
  const CategoryRequestsScreen({super.key});

  @override
  State<CategoryRequestsScreen> createState() => _CategoryRequestsScreenState();
}

class _CategoryRequestsScreenState extends State<CategoryRequestsScreen> {
  final db = FirebaseFirestore.instance;
  late final requests = db.collection('shops')
      .where('categoryReviewPending', isEqualTo: true).snapshots();
  bool busy = false;

  Future<void> review(List<ShopDocument> shops) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final catalog = await FirestoreService().getAllCategories();
      if (!mounted) return;
      final suggestion = _suggestion(shops.first.data(), shops.first.id);
      final decision = await showDialog<_Decision>(
        context: context,
        builder: (_) => _ReviewDialog(suggestion: suggestion, catalog: catalog),
      );
      if (decision == null) return;
      final target = decision.target;
      // Each decision commits together with its shop. An interrupted group
      // keeps only the unfinished shops in the queue.
      for (final shop in shops) {
        await db.runTransaction<void>((tx) async {
          final current = (await tx.get(shop.reference)).data();
          if (current == null || current['categoryReviewPending'] != true ||
              current['is_deleted'] == true ||
              ShopCategoryRequest.key(_suggestion(current, shop.id)) !=
                  ShopCategoryRequest.key(suggestion)) return;
          final updates = <String, dynamic>{
            'categoryReviewPending': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (target != null) {
            final ref = db.collection('categories').doc(target.categoryId);
            final record = (await tx.get(ref)).data();
            if (record == null && !decision.create || record?['is_deleted'] == true) {
              throw StateError('The selected category is unavailable. Open the request again.');
            }
            if (record == null) {
              tx.set(ref, {...target.toMap(), 'createdAt': FieldValue.serverTimestamp()});
            }
            updates['shopCategories'] = ShopCategoryRequest.assign(
              current['shopCategories'] as List, shop.id, {
                'categoryId': ref.id,
                'categoryName': record?['name'] ?? target.name,
                'icon': record?['icon'] ?? target.icon,
              },
            );
          }
          tx.update(shop.reference, updates);
        });
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Review could not finish. $error')),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Category requests')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text('Could not load category requests.'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final groups = <String, List<ShopDocument>>{};
        for (final shop in snapshot.data!.docs) {
          final key = ShopCategoryRequest.key(_suggestion(shop.data(), shop.id));
          if (shop.data()['is_deleted'] == true || key.isEmpty) continue;
          groups.putIfAbsent(key, () => []).add(shop);
        }
        final sorted = groups.values.toList()..sort((a, b) => b.length.compareTo(a.length));
        if (sorted.isEmpty) return const Center(child: Text('No pending category requests.'));
        return ListView(children: [
          if (busy) const LinearProgressIndicator(),
          for (final shops in sorted)
            ExpansionTile(
              title: Text(_suggestion(shops.first.data(), shops.first.id)),
              subtitle: Text('${shops.length} requesting shop${shops.length == 1 ? "" : "s"}'),
              children: [
                for (final shop in shops)
                  ListTile(title: Text(shop.data()['shopName']?.toString() ?? shop.id),
                      subtitle: Text(shop.id)),
                TextButton(onPressed: busy ? null : () => review(shops),
                    child: const Text('Review these shops')),
              ],
            ),
        ]);
      },
    ),
  );
}

class _Decision {
  final CategoryModel? target;
  final bool create;
  const _Decision(this.target, {this.create = false});
}

class _ReviewDialog extends StatefulWidget {
  final String suggestion;
  final List<CategoryModel> catalog;
  const _ReviewDialog({required this.suggestion, required this.catalog});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  String action = 'create';
  late String name = widget.suggestion;
  CategoryModel? selected;

  @override
  Widget build(BuildContext context) {
    final cleanName = ShopCategoryRequest.clean(name);
    final valid = action == 'keep' || (action == 'assign' && selected != null) ||
        (action == 'create' && cleanName.isNotEmpty && cleanName.length <= 80);
    return AlertDialog(
      title: Text('Review “${widget.suggestion}”'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButton<String>(
          value: action, isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'create', child: Text('List as official category')),
            DropdownMenuItem(value: 'assign', child: Text('Assign existing category')),
            DropdownMenuItem(value: 'keep', child: Text('Keep on shop profiles only')),
          ],
          onChanged: (v) => setState(() => action = v!),
        ),
        if (action == 'create')
          TextFormField(initialValue: name, maxLength: 80,
            decoration: const InputDecoration(labelText: 'Official category name'),
            onChanged: (v) => setState(() => name = v)),
        if (action == 'assign')
          DropdownButton<CategoryModel>(
            isExpanded: true, value: selected, hint: const Text('Select category'),
            items: [for (final c in widget.catalog)
              DropdownMenuItem(value: c, child: Text(c.name ?? c.categoryId))],
            onChanged: (v) => setState(() => selected = v),
          ),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: !valid ? null : () {
          CategoryModel? target;
          var create = false;
          if (action == 'assign') target = selected;
          if (action == 'create') {
            for (final c in widget.catalog) {
              if (ShopCategoryRequest.key(c.name ?? '') == ShopCategoryRequest.key(cleanName)) {
                target = c;
                break;
              }
            }
            create = target == null;
            target ??= CategoryModel(categoryId: ShopCategoryRequest.officialId(cleanName),
                name: cleanName, isDeleted: false);
          }
          Navigator.pop(context, _Decision(target, create: create));
        }, child: const Text('Apply')),
      ],
    );
  }
}
