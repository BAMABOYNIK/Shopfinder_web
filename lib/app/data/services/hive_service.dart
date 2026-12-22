import 'package:hive/hive.dart';

class HiveService {
  // Boxes
  static const String appBox = "appData";
  static const String customerBox = "customerLoginBox";
  static const String shopkeeperBox = "shopkeeperLoginBox";

  // Onboarding keys
  static const String seenKey = "seen_onboarding";

  // Location keys (new)
  static const String locationLatKey = "location_latitude";
  static const String locationLngKey = "location_longitude";
  static const String locationRadiusKey = "location_radius";
  static const String locationCityKey = "location_city";
  static const String locationAreaKey = "location_area";

  static const String rememberedEmailKey = "remembered_login_email";

  static Future<void> init() async {
    final boxes = await Future.wait([
      Hive.openBox(appBox),
      Hive.openBox(customerBox),
      Hive.openBox(shopkeeperBox),
    ]);
    final app = boxes[0], customer = boxes[1], shopkeeper = boxes[2];

    // Migrate only a remembered email from older versions, then permanently
    // remove any locally stored plaintext passwords.
    final existingEmail = app.get(rememberedEmailKey);
    if (existingEmail == null) {
      final legacyEmail = customer.get("email") ?? shopkeeper.get("email");
      if (legacyEmail is String && legacyEmail.trim().isNotEmpty) {
        await app.put(rememberedEmailKey, legacyEmail.trim());
      }
    }
    await customer.delete("password");
    await shopkeeper.delete("password");
  }

  // ── Onboarding ───────────────────────────────────────────────────────────────
  static bool isOnboardingShown() {
    final box = Hive.box(appBox);
    return box.get(seenKey, defaultValue: false);
  }

  static Future<void> setOnboardingShown() async {
    final box = Hive.box(appBox);
    await box.put(seenKey, true);
  }

  // ── Login convenience ───────────────────────────────────────────────────────
  // Firebase Auth persists the signed-in session. This stores only the email
  // shown on the login form; passwords are never persisted by the app.
  static Future<void> saveLoginEmail(String email) async {
    final box = Hive.box(appBox);
    await box.put(rememberedEmailKey, email.trim());

    // Defensive cleanup for users upgrading from older builds.
    await Hive.box(customerBox).delete("password");
    await Hive.box(shopkeeperBox).delete("password");
  }

  static String? getLoginEmail() {
    final value = Hive.box(appBox).get(rememberedEmailKey);
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static Future<void> clearLoginEmail() async {
    await Hive.box(appBox).delete(rememberedEmailKey);
    await clearCustomer();
    await clearShopkeeper();
  }

  // Backward-compatible logout helpers. Older controllers still call these
  // methods. They clear only role-specific local cache/login data; passwords
  // are never stored by the current app. The remembered email in appBox is
  // intentionally left untouched so the "remember email" preference can
  // survive logout. clearLoginEmail() removes that preference explicitly.
  static Future<void> clearCustomer() async {
    final box = Hive.box(customerBox);
    await box.clear();
  }

  static Future<void> clearShopkeeper() async {
    final box = Hive.box(shopkeeperBox);
    await box.clear();
  }

  // ── Location Storage (NEW) ───────────────────────────────────────────────────
  static Future<void> saveLocation({
    required double latitude,
    required double longitude,
    required double radiusKm,
    required String city,
    required String area,
  }) async {
    final box = Hive.box(appBox); // Store in main appData box

    await box.put(locationLatKey, latitude);
    await box.put(locationLngKey, longitude);
    await box.put(locationRadiusKey, radiusKm);
    await box.put(locationCityKey, city);
    await box.put(locationAreaKey, area);
  }

  /// Returns null if no location was ever saved
  static Map<String, dynamic>? getSavedLocation() {
    final box = Hive.box(appBox);

    final lat = box.get(locationLatKey);
    if (lat == null) return null;

    return {
      'latitude': lat as double,
      'longitude': box.get(locationLngKey) as double,
      'radiusKm': box.get(locationRadiusKey, defaultValue: 10.0) as double,
      'city': box.get(locationCityKey, defaultValue: 'Unknown City') as String,
      'area': box.get(locationAreaKey, defaultValue: 'Unknown Area') as String,
    };
  }

  /// Clear saved location (useful for logout / reset)
  static Future<void> clearLocation() async {
    final box = Hive.box(appBox);
    await box.delete(locationLatKey);
    await box.delete(locationLngKey);
    await box.delete(locationRadiusKey);
    await box.delete(locationCityKey);
    await box.delete(locationAreaKey);
  }
}
