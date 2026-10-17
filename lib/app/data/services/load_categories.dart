// ----------------------------------------------------------------------
// SEED 30 MASTER CATEGORIES (Run this ONLY ONCE)
// ----------------------------------------------------------------------
import 'package:cloud_firestore/cloud_firestore.dart';

final FirebaseFirestore _db = FirebaseFirestore.instance;

Future<void> seedMasterCategories() async {
  final List<Map<String, dynamic>> categories = [
    {"name": "General Store / Kirana", "icon": "general_store_kirana.png"},
    {"name": "Supermarket / Grocery Mart", "icon": "supermarket_grocery.png"},
    {"name": "Dairy & Milk Products", "icon": "dairy_milk.png"},
    {"name": "Bakery & Sweets", "icon": "bakery_sweets.png"},
    {"name": "Fruits & Vegetables", "icon": "fruits_vegetables.png"},
    {"name": "Meat & Chicken Shop", "icon": "meat_chicken.png"},
    {"name": "Fish Market", "icon": "fish_market.png"},
    {"name": "Medical / Pharmacy", "icon": "medical_pharmacy.png"},
    {"name": "Stationery & Book Shop", "icon": "stationery_books.png"},
    {"name": "Hardware / Electrical Store", "icon": "hardware_electrical.png"},
    {"name": "Mobile & Electronics Shop", "icon": "mobile_electronics.png"},
    {"name": "Clothing & Garments Shop", "icon": "clothing_garments.png"},
    {"name": "Pan Tapri / Cigarette Shop", "icon": "pan_cigarette.png"},
    {"name": "Tea & Coffee Stall", "icon": "tea_coffee.png"},
    {"name": "Snacks & Fast Food Center", "icon": "snacks_fastfood.png"},
    {"name": "Cosmetic & Beauty Store", "icon": "cosmetic_beauty.png"},
    {"name": "Home & Kitchen Appliances", "icon": "home_appliances.png"},
    {"name": "Footwear Shop", "icon": "footwear.png"},
    {"name": "Toys & Gift Shop", "icon": "toys_gifts.png"},
    {"name": "Flower Shop", "icon": "flower_shop.png"},
    {"name": "Jewelry & Accessories Shop", "icon": "jewelry.png"},
    {"name": "Pet Food & Pet Care Store", "icon": "pet_care.png"},
    {"name": "Dry Fruits Store", "icon": "dry_fruits.png"},
    {"name": "Auto Parts & Bike Accessories", "icon": "auto_parts.png"},
    {"name": "Printing & Xerox Shop", "icon": "printing_xerox.png"},
    {"name": "Sweet Corn / Juice Center", "icon": "sweetcorn_juice.png"},
    {"name": "Ice Cream & Frozen Foods", "icon": "icecream_frozen.png"},
    {"name": "Furniture Shop", "icon": "furniture.png"},
    {"name": "Organic Store", "icon": "organic.png"},
    {"name": "LPG / Gas Agency", "icon": "lpg_gas.png"},
  ];

  WriteBatch batch = _db.batch();

  for (int i = 0; i < categories.length; i++) {
    String categoryId =
        "CAT_${(i + 1).toString().padLeft(6, '0')}"; // CAT_000001 ... CAT_000030

    DocumentReference ref = _db.collection("categories").doc(categoryId);

    String iconFileName = categories[i]["icon"];
    String iconUrl =
        "https://firebasestorage.googleapis.com/v0/b/shopapp-cf253.firebasestorage.app/o/categories%2Ficons%2Flogowithbg.png?alt=media&token=d0028b66-c11f-42ba-a343-e535424b03df";

    batch.set(ref, {
      "categoryId": categoryId,
      "name": categories[i]["name"],
      "icon": iconUrl, // Update this later when you upload real icons
      "is_deleted": false,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  await batch.commit();
  print("30 Master Categories seeded successfully!");
}
