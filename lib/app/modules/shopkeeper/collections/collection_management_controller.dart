import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/shop_collection_model.dart';
import '../../../data/services/shop_collection_service.dart';
import '../../../data/services/shop_global.dart';

class CollectionManagementController extends GetxController {
  final ShopCollectionService _service = ShopCollectionService();

  final collections = <ShopCollectionModel>[].obs;
  final isLoading = true.obs;
  final isSaving = false.obs;
  final errorMessage = ''.obs;

  /// Empty ids are the virtual "All" choices and are never stored.
  final selectedRootCollectionId = ''.obs;
  final selectedSubCollectionId = ''.obs;
  final selectedThirdCollectionId = ''.obs;

  StreamSubscription<List<ShopCollectionModel>>? _subscription;

  String get shopId => ShopGlobal.instance.shopId ?? '';

  List<ShopCollectionModel> get rootCollections => _sorted(
        collections.where((item) => item.isRoot),
      );

  List<ShopCollectionModel> childrenOf(String parentId) => _sorted(
        collections.where((item) => item.parentCollectionId == parentId),
      );

  List<ShopCollectionModel> _sorted(Iterable<ShopCollectionModel> source) {
    final items = source.toList();
    items.sort((a, b) {
      final sort = a.sortOrder.compareTo(b.sortOrder);
      return sort != 0
          ? sort
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  ShopCollectionModel? collectionById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in collections) {
      if (item.collectionId == id) return item;
    }
    return null;
  }

  ShopCollectionModel? get selectedRootCollection {
    final item = collectionById(selectedRootCollectionId.value);
    return item?.isRoot == true ? item : null;
  }

  ShopCollectionModel? get selectedSubCollection {
    final item = collectionById(selectedSubCollectionId.value);
    return item?.parentCollectionId == selectedRootCollectionId.value
        ? item
        : null;
  }

  ShopCollectionModel? get selectedThirdCollection {
    final item = collectionById(selectedThirdCollectionId.value);
    return item?.parentCollectionId == selectedSubCollectionId.value
        ? item
        : null;
  }

  List<ShopCollectionModel> get selectedRootChildren {
    final root = selectedRootCollection;
    return root == null ? <ShopCollectionModel>[] : childrenOf(root.collectionId);
  }

  List<ShopCollectionModel> get selectedSubChildren {
    final sub = selectedSubCollection;
    return sub == null ? <ShopCollectionModel>[] : childrenOf(sub.collectionId);
  }

  int get totalSubCollectionCount =>
      collections.where((item) => !item.isRoot).length;

  @override
  void onInit() {
    super.onInit();

    final arguments = Get.arguments;
    if (arguments is Map) {
      selectedRootCollectionId.value =
          arguments['selectedCollectionId']?.toString() ?? '';
      selectedSubCollectionId.value =
          arguments['selectedSubCollectionId']?.toString() ?? '';
      selectedThirdCollectionId.value =
          arguments['selectedThirdCollectionId']?.toString() ?? '';
    }

    _listen();
  }

  void _listen() {
    if (shopId.isEmpty) {
      isLoading.value = false;
      errorMessage.value = 'Shop information is not available.';
      return;
    }

    _subscription = _service.watchCollections(shopId).listen(
      (items) {
        collections.assignAll(items);
        _validateSelection();
        errorMessage.value = '';
        isLoading.value = false;
      },
      onError: (Object error) {
        errorMessage.value = error.toString();
        isLoading.value = false;
      },
    );
  }

  void _validateSelection() {
    final root = selectedRootCollection;
    if (selectedRootCollectionId.value.isNotEmpty && root == null) {
      clearSelection();
      return;
    }

    final sub = selectedSubCollection;
    if (selectedSubCollectionId.value.isNotEmpty && sub == null) {
      selectedSubCollectionId.value = '';
      selectedThirdCollectionId.value = '';
      return;
    }

    if (selectedThirdCollectionId.value.isNotEmpty &&
        selectedThirdCollection == null) {
      selectedThirdCollectionId.value = '';
    }
  }

  void clearSelection() {
    selectedRootCollectionId.value = '';
    selectedSubCollectionId.value = '';
    selectedThirdCollectionId.value = '';
  }

  void selectRootCollection(String? collectionId) {
    selectedRootCollectionId.value = collectionId ?? '';
    selectedSubCollectionId.value = '';
    selectedThirdCollectionId.value = '';
  }

  void selectSubCollection(String? collectionId) {
    selectedSubCollectionId.value = collectionId ?? '';
    selectedThirdCollectionId.value = '';
  }

  void selectThirdCollection(String? collectionId) {
    selectedThirdCollectionId.value = collectionId ?? '';
  }

  Future<void> createRootCollection() async {
    await _showNameDialog(title: 'New collection', actionLabel: 'Create');
  }

  Future<void> createSubCollection(ShopCollectionModel parent) async {
    await _showNameDialog(
      title: 'New collection in ${parent.name}',
      actionLabel: 'Create',
      parentCollectionId: parent.collectionId,
    );
  }

  Future<void> renameCollection(ShopCollectionModel collection) async {
    await _showNameDialog(
      title: 'Rename collection',
      actionLabel: 'Save',
      collection: collection,
    );
  }

  Future<void> _showNameDialog({
    required String title,
    required String actionLabel,
    String? parentCollectionId,
    ShopCollectionModel? collection,
  }) async {
    // Let the dialog widget own its TextEditingController. Disposing a
    // controller immediately after Get.dialog completes can race with the
    // TextField/focus teardown (especially while the keyboard is visible),
    // which may trigger Flutter's `_dependents.isEmpty` assertion on cancel.
    final result = await Get.dialog<String>(
      _CollectionNameDialog(
        title: title,
        actionLabel: actionLabel,
        initialValue: collection?.name ?? '',
      ),
    );

    if (result == null || result.trim().isEmpty) return;

    try {
      isSaving.value = true;
      if (collection == null) {
        final created = await _service.createCollection(
          shopId: shopId,
          name: result,
          parentCollectionId: parentCollectionId,
        );
        _selectCreated(created);
      } else {
        await _service.renameCollection(
          shopId: shopId,
          collectionId: collection.collectionId,
          newName: result,
        );
      }
    } catch (e) {
      Get.snackbar('Could not save collection', _cleanError(e));
    } finally {
      isSaving.value = false;
    }
  }

  void _selectCreated(ShopCollectionModel created) {
    if (created.isRoot) {
      selectRootCollection(created.collectionId);
      return;
    }

    final parent = collectionById(created.parentCollectionId);
    if (parent == null) return;
    if (parent.isRoot) {
      selectedRootCollectionId.value = parent.collectionId;
      selectedSubCollectionId.value = created.collectionId;
      selectedThirdCollectionId.value = '';
      return;
    }

    selectedRootCollectionId.value = parent.parentCollectionId ?? '';
    selectedSubCollectionId.value = parent.collectionId;
    selectedThirdCollectionId.value = created.collectionId;
  }

  Future<void> deleteCollection(ShopCollectionModel collection) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Delete ${collection.name}?'),
        content: const Text(
          'A collection can only be deleted when it has no child collections '
          'and no products assigned to it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      isSaving.value = true;
      await _service.deleteCollection(shopId: shopId, collection: collection);
      if (collection.collectionId == selectedRootCollectionId.value) {
        clearSelection();
      } else if (collection.collectionId == selectedSubCollectionId.value) {
        selectedSubCollectionId.value = '';
        selectedThirdCollectionId.value = '';
      } else if (collection.collectionId == selectedThirdCollectionId.value) {
        selectedThirdCollectionId.value = '';
      }
    } catch (e) {
      Get.snackbar('Could not delete collection', _cleanError(e));
    } finally {
      isSaving.value = false;
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}

class _CollectionNameDialog extends StatefulWidget {
  const _CollectionNameDialog({
    required this.title,
    required this.actionLabel,
    required this.initialValue,
  });

  final String title;
  final String actionLabel;
  final String initialValue;

  @override
  State<_CollectionNameDialog> createState() => _CollectionNameDialogState();
}

class _CollectionNameDialogState extends State<_CollectionNameDialog> {
  late final TextEditingController _textController;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialValue);
  }

  void _close([String? result]) {
    if (_closing) return;
    _closing = true;

    // Release the keyboard/focus dependency before removing the route. Waiting
    // one frame avoids tearing down the focused EditableText and its inherited
    // dependencies in the same synchronous callback.
    FocusScope.of(context).unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pop<String>(result);
    });
  }

  void _submit() {
    _close(_textController.text.trim());
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _textController,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Name',
          hintText: 'Enter collection name',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: _closing ? null : () => _close(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _closing ? null : _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}

