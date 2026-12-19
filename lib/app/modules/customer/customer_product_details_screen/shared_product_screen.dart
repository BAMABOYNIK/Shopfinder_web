import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../routes/app_routes.dart';
import 'customer_product_details_screen.dart';

/// Resolves product IDs from a shared link against Firestore. Never trusts
/// product data encoded in the URL, and handles deleted/unavailable products.
class SharedProductScreen extends StatefulWidget {
  final String productId;

  const SharedProductScreen({super.key, required this.productId});

  @override
  State<SharedProductScreen> createState() => _SharedProductScreenState();
}

class _SharedProductScreenState extends State<SharedProductScreen> {
  late final Future<ProductModel?> _product = _fetchProduct();

  Future<ProductModel?> _fetchProduct() async {
    final results = await FirestoreService().getProductsByIds([widget.productId]);
    for (final result in results) {
      if (result.productId == widget.productId && result.isDeleted != true &&
          await FirestoreService().hasActiveCustomerRecharge(result.shopId)) {
        return result;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProductModel?>(
      future: _product,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final product = snapshot.data;
        if (snapshot.hasError || product == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shared product')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 68),
                    const SizedBox(height: 16),
                    const Text(
                      'This product is no longer available.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Get.offAllNamed(AppRoutes.userBottomNavBar),
                      child: const Text('Explore other products'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return CustomerProductDetailsScreen(product: product);
      },
    );
  }
}
