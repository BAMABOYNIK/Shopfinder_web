import 'app/data/services/announcement_service.dart';
import 'package:shopfinder/app/config/app_branding.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/data/services/customer_global_location_service.dart';
import 'app/data/services/firestore_service.dart';
import 'app/data/services/global_categories_service.dart';
import 'app/data/services/hive_service.dart';
import 'app/data/services/product_deep_link_service.dart';
import 'app/data/services/push_notification_service.dart';
import 'app/data/services/notification_actions.dart';
import 'app/modules/splash_screen/splash_binding.dart';
import 'app/modules/splash_screen/splash_screen.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Web App Check needs a reCAPTCHA site key registered for the website.
  // Pass it at build/run time with:
  // --dart-define=FIREBASE_APP_CHECK_WEB_KEY=your-site-key
  const webAppCheckKey = String.fromEnvironment('FIREBASE_APP_CHECK_WEB_KEY');

  if (kIsWeb) {
    if (webAppCheckKey.isNotEmpty) {
      await FirebaseAppCheck.instance.activate(
        webProvider: ReCaptchaV3Provider(webAppCheckKey),
      );
      await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
    }
  } else {
    await FirebaseAppCheck.instance.activate(
      androidProvider:
          kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    );
    await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);

    // Do not request notification permission automatically on Web. Browsers,
    // especially iPhone Safari/PWA, require notification opt-in from a user
    // gesture. Core web functionality must not depend on notifications.
    await PushNotificationService.instance.initialize();
  }


  await ProductDeepLinkService.initialize();

  await Hive.initFlutter();
  await HiveService.init();
  Get.put(FirestoreService());
  Get.put(GlobalCategoriesService());
  await Get.find<GlobalCategoriesService>().initialize();
  Get.put(GlobalLocationService());
  await Get.find<GlobalLocationService>().initialize();

  NotificationActions.instance.initialize();
  Announcements.instance.start();
  runApp(const MonomartApp());
}

class MonomartApp extends StatelessWidget {
  const MonomartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppBranding.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      scrollBehavior: const MonomartScrollBehavior(),
      initialRoute: AppRoutes.splashScreen,
      getPages: AppRoutes.routes,
      unknownRoute: GetPage(
        name: '/notfound',
        page: () => const SplashScreen(),
        binding: SplashBinding(),
      ),
    );
  }
}


class MonomartScrollBehavior extends MaterialScrollBehavior {
  const MonomartScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}
