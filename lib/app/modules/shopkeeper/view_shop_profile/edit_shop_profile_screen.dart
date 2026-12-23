import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../widgets/multi_select_category_bottom_sheet.dart';

class EditShopProfileScreen extends StatefulWidget {
  const EditShopProfileScreen({super.key});

  @override
  State<EditShopProfileScreen> createState() => _EditShopProfileScreenState();
}

class _EditShopProfileScreenState extends State<EditShopProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestore = FirebaseFirestore.instance;
  final _firestoreService = FirestoreService();

  late final TextEditingController _shopNameController;
  late final TextEditingController _subCategoryController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _descriptionController;

  final RxList<Map<String, dynamic>> _selectedCategories =
      <Map<String, dynamic>>[].obs;
  final List<Map<String, dynamic>> _allCategories = <Map<String, dynamic>>[];

  late final Set<String> _initialCategoryIds;
  bool _isLoadingCategories = false;
  bool _isSaving = false;
  bool _isOpen = true;
  String _cardContentMode = 'products';

  ShopGlobal get _shop => ShopGlobal.instance;

  @override
  void initState() {
    super.initState();
    _shopNameController = TextEditingController(text: _shop.shopName ?? '');
    _subCategoryController = TextEditingController(
      text: _shop.subCategory ?? '',
    );
    _phoneController = TextEditingController(text: _shop.shopPhone ?? '');
    _emailController = TextEditingController(text: _shop.email ?? '');
    _descriptionController = TextEditingController(
      text: _shop.description ?? '',
    );

    _selectedCategories.assignAll(
      (_shop.shopCategories ?? const <Map<String, dynamic>>[])
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
    _initialCategoryIds = _selectedCategories.map((item) => item['categoryId'].toString()).toSet();
    _isOpen = _shop.isOpen;
    _cardContentMode =
        (_shop.shopCardContentMode ?? '').toLowerCase() == 'insights'
            ? 'insights'
            : 'products';

    _loadCategories();
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _subCategoryController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final categories = await _firestoreService.getAllCategories();
      if (!mounted) return;
      _allCategories
        ..clear()
        ..addAll(
          categories.map(
            (cat) => <String, dynamic>{
              'categoryId': cat.categoryId,
              'categoryName': cat.name,
              'icon': cat.icon,
            },
          ),
        );
    } catch (_) {
      if (mounted) {
        Get.snackbar(
          'Categories unavailable',
          'Existing categories are preserved. New categories could not be loaded.',
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingCategories = false);
    }
  }

  void _toggleCategory(Map<String, dynamic> category) {
    final id = category['categoryId']?.toString();
    final exists = _selectedCategories.any(
      (item) => item['categoryId']?.toString() == id,
    );
    if (exists) {
      _selectedCategories.removeWhere(
        (item) => item['categoryId']?.toString() == id,
      );
    } else {
      _selectedCategories.add(Map<String, dynamic>.from(category));
    }
    _selectedCategories.refresh();
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedCategories.isEmpty) {
      Get.snackbar(
        'Category required',
        'Select at least one shop category.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }

    final shopId = _shop.shopId;
    if (!validDocumentId(shopId)) {
      Get.snackbar(
        'Shop not found',
        'Unable to update this shop profile.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final ref = _firestore.collection('shops').doc(shopId);
      final fields = <String, dynamic>{
        'shopName': _shopNameController.text.trim(),
        'subCategory': _subCategoryController.text.trim(),
        'shopPhone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'description': _descriptionController.text.trim(),
        'shopCardContentMode': _cardContentMode,
        'isOpen': _isOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final selectedIds = _selectedCategories.map((item) => item['categoryId'].toString()).toSet();
      final removed = _initialCategoryIds.difference(selectedIds);
      final added = selectedIds.difference(_initialCategoryIds);
      if (removed.isEmpty && added.isEmpty) {
        await ref.update(fields);
      } else {
        await _firestore.runTransaction<void>((tx) async {
          final record = (await tx.get(ref)).data();
          final categories = List<dynamic>.of(record?['shopCategories'] ?? []);
          categories.removeWhere((item) => item is Map && removed.contains(item['categoryId']));
          for (final item in _selectedCategories) {
            if (added.contains(item['categoryId']) && !categories.any(
                (c) => c is Map && c['categoryId'] == item['categoryId'])) {
              categories.add(item);
            }
          }
          tx.update(ref, {...fields, 'shopCategories': categories});
        });
      }

      await _reloadShop();
      if (!mounted) return;

      Get.back(result: true);
      Get.snackbar(
        'Profile updated',
        'Your shop profile changes were saved successfully.',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
      if (!mounted) return;
      Get.snackbar(
        'Update failed',
        'Could not save shop profile: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _reloadShop() async {
    final shopId = _shop.shopId;
    if (!validDocumentId(shopId)) return;

    final doc = await _firestore.collection('shops').doc(shopId).get();
    final data = doc.data();
    if (data == null) return;

    if (!mounted || ShopGlobal.instance.shopId != shopId) return;
    ShopGlobal.instance.setShop(ShopModel.fromMap({...data, 'shopId': doc.id}));
    if (mounted) setState(() {});
  }

  Future<void> _openManagedEditor(String route) async {
    await Get.toNamed(route);
    await _reloadShop();

    // Insight management can also change the shop-card mode. Keep this edit
    // form in sync without overwriting other unsaved text-field changes.
    if (route == AppRoutes.shopInsight && mounted) {
      setState(() {
        _cardContentMode =
            (_shop.shopCardContentMode ?? '').toLowerCase() == 'insights'
                ? 'insights'
                : 'products';
      });
    }
  }

  Future<void> _deleteBanner(String imageUrl) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete banner?'),
        content: const Text('This banner will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !validDocumentId(_shop.shopId)) return;

    try {
      try {
        await StorageService.deleteShopBanner(imageUrl);
      } catch (_) {
        // A banner may be an external URL, so storage cleanup is best effort.
      }
      await _firestore.collection('shops').doc(_shop.shopId).update({
        'banners': FieldValue.arrayRemove([imageUrl]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      ShopGlobal.instance.removeBanner(imageUrl);
      await _reloadShop();
      Get.snackbar('Deleted', 'Banner removed successfully.');
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to delete banner: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Edit Shop Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Save',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
          children: [
            _sectionTitle('Basic Information', Icons.storefront_outlined),
            _card(
              children: [
                _textField(
                  controller: _shopNameController,
                  label: 'Shop Name *',
                  icon: Icons.store_rounded,
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Shop name is required'
                      : null,
                ),
                const SizedBox(height: 14),
                _textField(
                  controller: _subCategoryController,
                  label: 'Sub Category',
                  icon: Icons.label_outline,
                ),
                const SizedBox(height: 14),
                _textField(
                  controller: _descriptionController,
                  label: 'Shop Description',
                  icon: Icons.notes_rounded,
                  maxLines: 4,
                  maxLength: 350,
                ),
              ],
            ),
            const SizedBox(height: 18),
            _sectionTitle('Shop Categories', Icons.category_outlined),
            _card(
              children: [
                InkWell(
                  onTap: _isLoadingCategories || _allCategories.isEmpty
                      ? null
                      : () {
                          Get.bottomSheet(
                            MultiSelectCategoryBottomSheet(
                              allCategories: _allCategories,
                              selectedCategories: _selectedCategories,
                              onToggle: _toggleCategory,
                            ),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          );
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.category_rounded, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Obx(
                            () => Text(
                              _isLoadingCategories
                                  ? 'Loading categories...'
                                  : _selectedCategories.isEmpty
                                      ? 'Select shop categories *'
                                      : '${_selectedCategories.length} categor${_selectedCategories.length == 1 ? 'y' : 'ies'} selected',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down_rounded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Obx(
                  () => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _selectedCategories
                        .map(
                          (cat) => Chip(
                            label: Text(
                              cat['categoryName']?.toString() ?? 'Category',
                            ),
                            onDeleted: () => _toggleCategory(cat),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _sectionTitle('Contact Information', Icons.contact_phone_outlined),
            _card(
              children: [
                _textField(
                  controller: _phoneController,
                  label: 'Shop Phone *',
                  icon: Icons.phone_rounded,
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    final phone = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
                    if (phone.isEmpty) return 'Shop phone is required';
                    if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(phone)) {
                      return 'Enter a valid phone number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _textField(
                  controller: _emailController,
                  label: 'Shop Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty) return null;
                    return GetUtils.isEmail(email)
                        ? null
                        : 'Enter a valid email address';
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            _sectionTitle('Business Status', Icons.toggle_on_outlined),
            _card(
              padding: EdgeInsets.zero,
              children: [
                SwitchListTile.adaptive(
                  value: _isOpen,
                  onChanged: (value) => setState(() => _isOpen = value),
                  title: const Text(
                    'Shop is open',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    _isOpen
                        ? 'Customers will see your shop as open.'
                        : 'Customers will see your shop as closed.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _sectionTitle('Shop Card Display', Icons.view_carousel_outlined),
            _card(
              padding: EdgeInsets.zero,
              children: [
                RadioListTile<String>(
                  value: 'products',
                  groupValue: _cardContentMode,
                  onChanged: (value) =>
                      setState(() => _cardContentMode = value ?? 'products'),
                  title: const Text('Products'),
                  subtitle: const Text('Show products on your shop card.'),
                ),
                RadioListTile<String>(
                  value: 'insights',
                  groupValue: _cardContentMode,
                  onChanged: (_shop.currentShop?.insightPhotoLimit ?? 0) > 0
                      ? (value) => setState(
                            () => _cardContentMode = value ?? 'products',
                          )
                      : null,
                  title: const Text('Insights'),
                  subtitle: Text(
                    (_shop.currentShop?.insightPhotoLimit ?? 0) > 0
                        ? 'Show Insight photos on your shop card.'
                        : 'Not included in the current package.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _sectionTitle('Location & Hours', Icons.place_outlined),
            _managementCard(
              icon: Icons.location_on_outlined,
              title: 'Shop Location',
              subtitle: _displayAddress(),
              onTap: () =>
                  _openManagedEditor(AppRoutes.shopkeeperLocationScreen),
            ),
            const SizedBox(height: 10),
            _managementCard(
              icon: Icons.access_time_rounded,
              title: 'Weekly Timings',
              subtitle: 'Edit opening and closing hours for every day.',
              onTap: () =>
                  _openManagedEditor(AppRoutes.shopkeeperShopTimeScreen),
            ),
            const SizedBox(height: 18),
            _sectionTitle('Images & Customer Content', Icons.image_outlined),
            _managementCard(
              icon: Icons.photo_library_outlined,
              title: 'Shop Logo & Gallery',
              subtitle:
                  '${_shop.shopImages?.length ?? 0} gallery image(s) • update logo and photos',
              onTap: () => _openManagedEditor(AppRoutes.shopGallery),
            ),
            const SizedBox(height: 10),
            _managementCard(
              icon: Icons.auto_awesome_outlined,
              title: 'Insight Photos',
              subtitle:
                  '${_shop.insightImages?.length ?? 0} Insight image(s) • package limits apply',
              onTap: () => _openManagedEditor(AppRoutes.shopInsight),
            ),
            const SizedBox(height: 16),
            _bannerEditor(context),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 19),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Shop ID, owner ID, verification, referral data, package limits and usage quotas are protected and cannot be edited by the shop owner.',
                      style: TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _saveProfile,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isSaving ? 'Saving...' : 'Save Profile'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bannerEditor(BuildContext context) {
    final banners = List<String>.from(_shop.banners ?? const <String>[]);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.panorama_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shop Banners',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Add or remove promotional banners.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  AddBannerBottomSheet.show(
                    context: context,
                    onSave: (_) async {
                      await _reloadShop();
                    },
                  );
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Add'),
              ),
            ],
          ),
          if (banners.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: banners.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final imageUrl = banners[index];
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          width: 150,
                          height: 92,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            width: 150,
                            color: Colors.grey.shade200,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            width: 150,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: IconButton(
                          tooltip: 'Remove banner',
                          onPressed: () => _deleteBanner(imageUrl),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withOpacity(.58),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(32, 32),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'No banners added yet.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required List<Widget> children,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _managementCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _displayAddress() {
    final address = _shop.address;
    if (address == null || address.isEmpty) return 'Add or update shop address.';
    final parts = <String>[
      address['shopNo']?.toString() ?? '',
      address['street']?.toString() ?? '',
      address['area']?.toString() ?? '',
      address['city']?.toString() ?? '',
      address['state']?.toString() ?? '',
      address['pincode']?.toString() ?? '',
    ].where((item) => item.trim().isNotEmpty).toList();
    return parts.isEmpty ? 'Add or update shop address.' : parts.join(', ');
  }
}
