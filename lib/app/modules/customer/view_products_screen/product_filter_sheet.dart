import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_visibility_model.dart';
import 'product_filter_model.dart';
import 'view_products_controller.dart';

class ProductFilterSheet extends StatefulWidget {
  final ViewProductsController controller;

  const ProductFilterSheet({
    super.key,
    required this.controller,
  });

  @override
  State<ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<ProductFilterSheet> {
  late ProductFilterModel draft;
  late final TextEditingController minPrice;
  late final TextEditingController maxPrice;

  @override
  void initState() {
    super.initState();
    draft = widget.controller.advancedFilters.value;
    minPrice = TextEditingController(
      text: draft.minPrice?.toStringAsFixed(0) ?? '',
    );
    maxPrice = TextEditingController(
      text: draft.maxPrice?.toStringAsFixed(0) ?? '',
    );
  }

  @override
  void dispose() {
    minPrice.dispose();
    maxPrice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        draft = const ProductFilterModel();
                        minPrice.clear();
                        maxPrice.clear();
                      });
                    },
                    child: const Text('Reset'),
                  ),
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  const _Heading('Price range'),
                  Row(
                    children: [
                      Expanded(child: _priceField(minPrice, 'Minimum')),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Text('to'),
                      ),
                      Expanded(child: _priceField(maxPrice, 'Maximum')),
                    ],
                  ),
                  const _Heading('Maximum nearby distance'),
                  Wrap(
                    spacing: 8,
                    children: [2.0, 5.0, 10.0, 20.0]
                        .map(
                          (km) => ChoiceChip(
                            label: Text('${km.toInt()} km'),
                            selected: draft.maxDistanceKm == km,
                            onSelected: (selected) {
                              setState(() {
                                draft = draft.copyWith(
                                  maxDistanceKm: selected ? km : null,
                                  clearMaxDistance: !selected,
                                );
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const _Heading('Minimum discount'),
                  Wrap(
                    spacing: 8,
                    children: [0, 10, 20, 30, 50]
                        .map(
                          (value) => ChoiceChip(
                            label: Text(value == 0 ? 'Any' : '$value%+'),
                            selected: draft.minDiscountPercent == value,
                            onSelected: (_) {
                              setState(() {
                                draft = draft.copyWith(
                                  minDiscountPercent: value,
                                );
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const _Heading('Availability and shop'),
                  _toggle(
                    'In stock',
                    draft.inStockOnly,
                    (value) => draft = draft.copyWith(inStockOnly: value),
                  ),
                  _toggle(
                    'Open now',
                    draft.openNowOnly,
                    (value) => draft = draft.copyWith(openNowOnly: value),
                  ),
                  _toggle(
                    'Verified shops',
                    draft.verifiedShopOnly,
                    (value) =>
                        draft = draft.copyWith(verifiedShopOnly: value),
                  ),
                  _toggle(
                    'Home delivery',
                    draft.deliveryOnly,
                    (value) => draft = draft.copyWith(deliveryOnly: value),
                  ),
                  _toggle(
                    'Offers only',
                    draft.offersOnly,
                    (value) => draft = draft.copyWith(offersOnly: value),
                  ),
                  const _Heading('Product reach'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ProductReach.values.map((reach) {
                      final selected = draft.reaches.contains(reach);
                      return FilterChip(
                        label: Text(_reachLabel(reach)),
                        selected: selected,
                        onSelected: (value) {
                          setState(() {
                            final reaches =
                                Set<ProductReach>.from(draft.reaches);
                            if (value) {
                              reaches.add(reach);
                            } else {
                              reaches.remove(reach);
                            }
                            draft = draft.copyWith(reaches: reaches);
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () {
                    final min = double.tryParse(minPrice.text.trim());
                    final max = double.tryParse(maxPrice.text.trim());

                    if (min != null && max != null && min > max) {
                      Get.snackbar(
                        'Invalid price range',
                        'Minimum price cannot be greater than maximum price.',
                        snackPosition: SnackPosition.BOTTOM,
                      );
                      return;
                    }

                    widget.controller.updateAdvancedFilters(
                      draft.copyWith(
                        minPrice: min,
                        maxPrice: max,
                        clearMinPrice: min == null,
                        clearMaxPrice: max == null,
                      ),
                    );
                    Get.back();
                  },
                  child: const Text('Apply filters'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceField(
    TextEditingController controller,
    String hint,
  ) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        prefixText: '₹ ',
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _toggle(
    String label,
    bool value,
    ValueChanged<bool> setter,
  ) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: (next) => setState(() => setter(next)),
    );
  }

  String _reachLabel(ProductReach reach) {
    switch (reach) {
      case ProductReach.nearby:
        return 'Nearby';
      case ProductReach.city:
        return 'City';
      case ProductReach.state:
        return 'State';
      case ProductReach.national:
        return 'National';
    }
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
    );
  }
}
