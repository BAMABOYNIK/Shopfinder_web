/*import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';

class CustomerProductDetailsController extends GetxController {
  final ProductModel product;

  // ── Observable State ───────────────────────────────────────────────────────
  final currentImageIndex = 0.obs;
  late final List<String> allImages;

  // ── Page Controller ────────────────────────────────────────────────────────
  final pageController = PageController();

  CustomerProductDetailsController({required this.product}) {
    allImages = [
      if (product.mainImage != null) product.mainImage!,
      ...?product.galleryImages,
    ];
  }

  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  // ── Methods ────────────────────────────────────────────────────────────────
  void updateCurrentImageIndex(int index) {
    currentImageIndex.value = index;
  }

  void jumpToImage(int index) {
    currentImageIndex.value = index;
    pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void onShare() {
    Get.snackbar(
      "Share",
      "Share functionality will be implemented soon",
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
*/
/*import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/customer_engagement_service.dart';
import '../../../data/services/firestore_service.dart';

class CustomerProductDetailsController extends GetxController {
  final ProductModel product;

  // ── Observable State ───────────────────────────────────────────────────────
  final currentImageIndex = 0.obs;
  final isSubmittingRequest = false.obs;
  late final List<String> allImages;

  // ── Page Controller ────────────────────────────────────────────────────────
  final pageController = PageController();

  final FirestoreService _firestoreService = FirestoreService();
  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  CustomerProductDetailsController({required this.product}) {
    allImages = [
      if (product.mainImage != null && product.mainImage!.trim().isNotEmpty)
        product.mainImage!,
      ...?product.galleryImages,
    ];
  }

  bool get isInStock => product.generalAttributes?['inStock'] == true;

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  // ── Methods ────────────────────────────────────────────────────────────────
  void updateCurrentImageIndex(int index) {
    currentImageIndex.value = index;
  }

  void jumpToImage(int index) {
    currentImageIndex.value = index;
    pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<String?> submitEnquiry({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
  }) {
    return _submitRequest(
      quantity: quantity,
      fulfilmentMethod: fulfilmentMethod,
      message: message,
      orderIntent: false,
    );
  }

  Future<String?> requestOrder({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
  }) {
    return _submitRequest(
      quantity: quantity,
      fulfilmentMethod: fulfilmentMethod,
      message: message,
      orderIntent: true,
    );
  }

  Future<String?> _submitRequest({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
    required bool orderIntent,
  }) async {
    if (isSubmittingRequest.value) return null;

    final shopId = product.shopId?.trim() ?? '';
    if (shopId.isEmpty) {
      Get.snackbar('Shop unavailable', 'This product is not linked to a shop.');
      return null;
    }

    if (orderIntent && !isInStock) {
      Get.snackbar('Out of stock', 'This product cannot be ordered right now.');
      return null;
    }

    isSubmittingRequest.value = true;
    try {
      // A fresh server check is required even for an already-open detail page.
      if (!await _firestoreService.hasActiveCustomerRecharge(shopId)) {
        throw StateError('This shop is currently unavailable.');
      }
      final shop = await _firestoreService.getShop(shopId);
      if (shop == null ||
          shop.isDeleted == true ||
          !shop.hasActiveRecharge) {
        throw StateError('This shop is currently unavailable.');
      }

      final cleanMessage = message?.trim();
      final requestMessage = orderIntent
          ? [
        'ORDER REQUEST',
        if (cleanMessage != null && cleanMessage.isNotEmpty) cleanMessage,
      ].join(' — ')
          : cleanMessage;

      final enquiryId = await _engagement.createProductEnquiry(
        product: product,
        shop: shop,
        fulfilmentMethod: fulfilmentMethod,
        quantity: quantity < 1 ? 1 : quantity,
        message: requestMessage,
      );

      Get.snackbar(
        orderIntent ? 'Order request sent' : 'Enquiry sent',
        orderIntent
            ? 'The shop must confirm your request before it becomes an order.'
            : 'The shopkeeper will be able to respond from Product Enquiries.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return enquiryId;
    } catch (e) {
      Get.snackbar(
        orderIntent ? 'Unable to request order' : 'Unable to send enquiry',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    } finally {
      isSubmittingRequest.value = false;
    }
  }

  void onShare() {
    Get.snackbar(
      'Share',
      'Share functionality will be implemented soon',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
*/

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/product_sharing_service.dart';
import '../../../data/services/customer_engagement_service.dart';
import '../../../data/services/firestore_service.dart';

class CustomerProductDetailsController extends GetxController {
  final ProductModel product;

  // ── Observable State ───────────────────────────────────────────────────────
  final currentImageIndex = 0.obs;
  final isSubmittingRequest = false.obs;
  late final List<String> allImages;

  // ── Page Controller ────────────────────────────────────────────────────────
  final pageController = PageController();

  final FirestoreService _firestoreService = FirestoreService();
  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  CustomerProductDetailsController({required this.product}) {
    allImages = [
      if (product.mainImage != null && product.mainImage!.trim().isNotEmpty)
        product.mainImage!,
      ...?product.galleryImages,
    ];
  }

  bool get isInStock => product.generalAttributes?['inStock'] == true;

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  // ── Methods ────────────────────────────────────────────────────────────────
  void updateCurrentImageIndex(int index) {
    currentImageIndex.value = index;
  }

  void jumpToImage(int index) {
    currentImageIndex.value = index;
    pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<String?> submitEnquiry({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
  }) {
    return _submitRequest(
      quantity: quantity,
      fulfilmentMethod: fulfilmentMethod,
      message: message,
      orderIntent: false,
    );
  }

  Future<String?> requestOrder({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
  }) {
    return _submitRequest(
      quantity: quantity,
      fulfilmentMethod: fulfilmentMethod,
      message: message,
      orderIntent: true,
    );
  }

  Future<String?> _submitRequest({
    required int quantity,
    required String fulfilmentMethod,
    String? message,
    required bool orderIntent,
  }) async {
    if (isSubmittingRequest.value) return null;

    final shopId = product.shopId?.trim() ?? '';
    if (shopId.isEmpty) {
      Get.snackbar('Shop unavailable', 'This product is not linked to a shop.');
      return null;
    }

    if (orderIntent && !isInStock) {
      Get.snackbar('Out of stock', 'This product cannot be ordered right now.');
      return null;
    }

    isSubmittingRequest.value = true;
    try {
      // A fresh server check is required even for an already-open detail page.
      if (!await _firestoreService.hasActiveCustomerRecharge(shopId)) {
        throw StateError('This shop is currently unavailable.');
      }
      final shop = await _firestoreService.getShop(shopId);
      if (shop == null ||
          shop.isDeleted == true ||
          !shop.hasActiveRecharge) {
        throw StateError('This shop is currently unavailable.');
      }

      final cleanMessage = message?.trim();
      final requestMessage = orderIntent
          ? [
        'ORDER REQUEST',
        if (cleanMessage != null && cleanMessage.isNotEmpty) cleanMessage,
      ].join(' — ')
          : cleanMessage;

      final enquiryId = await _engagement.createProductEnquiry(
        product: product,
        shop: shop,
        fulfilmentMethod: fulfilmentMethod,
        quantity: quantity < 1 ? 1 : quantity,
        message: requestMessage,
      );

      /*Get.snackbar(
        orderIntent ? 'Order request sent' : 'Enquiry sent',
        orderIntent
            ? 'The shop must confirm your request before it becomes an order.'
            : 'The shopkeeper will be able to respond from Product Enquiries.',
        snackPosition: SnackPosition.BOTTOM,
      );*/
      Get.snackbar(
        orderIntent
            ? 'Order Request Submitted!'
            : 'Enquiry Sent Successfully!',
        orderIntent
            ? 'Your order request has been sent to the shopkeeper. '
            'Your order will be confirmed once the shopkeeper accepts it.'
            : 'Your enquiry has been sent to the shopkeeper successfully. '
            'Please wait for the shopkeeper to respond.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFE8F5E9),
        colorText: const Color(0xFF1B5E20),
        icon: const Icon(
          Icons.check_circle,
          color: Color(0xFF2E7D32),
        ),
        borderRadius: 12,
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 4),
      );
      return enquiryId;
    } catch (e) {
      Get.snackbar(
        orderIntent ? 'Unable to request order' : 'Unable to send enquiry',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    } finally {
      isSubmittingRequest.value = false;
    }
  }

  Future<void> onShare(BuildContext context) =>
      ProductSharingService.shareProduct(context, product);
}
