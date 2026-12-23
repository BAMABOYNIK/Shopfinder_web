import 'package:get/get.dart';
import 'package:shopfinder/app/modules/auth/login_screen/login_screen.dart';
import 'package:shopfinder/app/modules/auth/login_screen/login_screen_binding.dart';
import 'package:shopfinder/app/modules/auth/user_profile_screen/UserProfileScreen.dart';
import 'package:shopfinder/app/modules/auth/user_profile_screen/user_profile_binding.dart';
import 'package:shopfinder/app/modules/customer/change_password_screen/change_password_binding.dart';
import 'package:shopfinder/app/modules/customer/change_password_screen/change_password_screen.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/customer_dashboard_binding.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/customer_dashboard_screen.dart';
import 'package:shopfinder/app/modules/customer/customer_widgets/customer_bottom_nav_bar.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_services_binding.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_services_screen.dart';
import 'package:shopfinder/app/modules/customer/view_products_screen/view_products_binding.dart';
import 'package:shopfinder/app/modules/customer/view_products_screen/view_products_screen.dart';
import 'package:shopfinder/app/modules/onboarding_screen/onboarding_binding.dart';
import 'package:shopfinder/app/modules/onboarding_screen/onboarding_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/add_product/add_product_binding.dart';
import 'package:shopfinder/app/modules/shopkeeper/add_product/add_product_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/create_shop/create_shop_binding.dart';
import 'package:shopfinder/app/modules/shopkeeper/create_shop/create_shop_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/collections/collection_management_binding.dart';
import 'package:shopfinder/app/modules/shopkeeper/collections/collection_management_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_list/product_list_binding.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_list/product_list_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_dashboard/shop_dashboard_binding.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_dashboard/shop_dashboard_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_location/shop_location_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_timing/shop_timing_screen.dart';
import 'package:shopfinder/app/modules/splash_screen/splash_binding.dart';
import 'package:shopfinder/app/modules/splash_screen/splash_screen.dart';

import '../data/models/product_model.dart';
import '../data/models/shop_model.dart';
import '../modules/customer/customer_widgets/customer_recharge_gate.dart';
import '../modules/auth/user_profile_update_screen/user_profile_update_controller.dart';
import '../modules/auth/user_profile_update_screen/user_profile_update_screen.dart';
import '../modules/auth/user_registration_screen/user_registration_binding.dart';
import '../modules/auth/user_registration_screen/user_registration_page.dart';
import '../modules/customer/category_products_full_screen/category_products_full_binding.dart';
import '../modules/customer/category_products_full_screen/category_products_full_screen.dart';
import '../modules/customer/category_wise_products/category_wise_products_binding.dart';
import '../modules/customer/category_wise_products/category_wise_products_screen.dart';
import '../modules/customer/customer_map_view/customer_map_view_binding.dart';
import '../modules/customer/customer_map_view/customer_map_view_screen.dart';
import '../modules/customer/customer_product_details_screen/customer_product_details_binding.dart';
import '../modules/customer/customer_product_details_screen/customer_product_details_screen.dart';
import '../modules/customer/customer_profile_view/customer_profile_binding.dart';
import '../modules/customer/customer_profile_view/customer_profile_screen.dart';
import '../modules/customer/notification_screen/notification_binding.dart';
import '../modules/customer/notification_screen/notification_screen.dart';
import '../modules/customer/customer_setting_screen/settings_binding.dart';
import '../modules/customer/customer_setting_screen/settings_view_page.dart';
import '../modules/feedback/report_feedback_binding.dart';
import '../modules/feedback/report_feedback_screen.dart';
import '../modules/customer/customers_shop_details/customers_shop_details_binding.dart';
import '../modules/customer/customers_shop_details/customers_shop_details_screen.dart';
import '../modules/shopkeeper/shop_gallery/shop_gallery_binding.dart';
import '../modules/shopkeeper/shop_gallery/shop_gallery_screen.dart';
import '../modules/shopkeeper/shop_insight/shop_insight_binding.dart';
import '../modules/shopkeeper/shop_insight/shop_insight_screen.dart';
import '../modules/shopkeeper/shop_location/shop_location_binding.dart';
import '../modules/shopkeeper/shop_settings/shop_settings_screen.dart';
import '../modules/shopkeeper/shop_timing/shop_timing_binding.dart';
import '../modules/shopkeeper/order_requests/order_requests_binding.dart';
import '../modules/shopkeeper/order_requests/order_requests_screen.dart';
import '../modules/customer/customer_orders/customer_orders_screen.dart';
import '../modules/customer/customer_engagement/customer_engagement_binding.dart';
import '../modules/customer/customer_engagement/customer_engagement_screen.dart';
import '../modules/shopkeeper/product_enquiries/product_enquiries_binding.dart';
import '../modules/shopkeeper/product_enquiries/product_enquiries_screen.dart';
import '../modules/shopkeeper/product_enquiries/product_enquiry_analytics_binding.dart';
import '../modules/shopkeeper/product_enquiries/product_enquiry_analytics_screen.dart';
import '../modules/admin/discovery_configuration/discovery_configuration_binding.dart';
import '../modules/admin/discovery_configuration/discovery_configuration_screen.dart';

class AppRoutes {
  static const splashScreen = '/splash_screen';
  static const onboardingScreen = '/onboarding_screen';
  static const loginScreen = '/login_screen';
  static const registerUser = '/register_user';
  static const updateUserProfile = '/update_user_profile';
  static const userProfileScreen = '/user_profile_screen';
  static const createShop = '/create_shop';
  static const shopDashboard = '/shop_dashboard';
  static const addProduct = '/add_product';
  static const productListScreen = '/product_list_screen';
  static const collectionManagement = '/collection-management';
  static const shopkeeperShopTimeScreen = '/shopkeeper_shop_time_screen';
  static const shopkeeperRechargePackage =
      '/recharge_page.dart'; // Recharge package
  static const shopkeeperLocationScreen = '/shopkeeper_location_screen';
  static const shopSettings = '/shop-settings';
  static const shopGallery = '/shop-gallery';
  static const shopInsight = '/shop-insight';
  static const userBottomNavBar = '/user_bottom_nav_bar';
  static const customerDashboardScreen = '/customer_dashboard_screen';
  static const customerViewProfile = '/customer_view_profile';
  static const customerMapView = '/customer_map_view';
  static const customerCategoryProducts = '/customer_category_products';
  static const customerCategoryProductsFull = '/category-products-full';
  static const customersShopDetails = '/customers_shop_details';
  static const customerSettingsScreen = '/customers_settings_screen';
  static const customerViewProductScreen = '/customer_view_product_screen';
  static const customerChangePasswordScreen =
      '/customer_change_password_screen';
  static const customerProductDetailsScreen =
      '/customers_product_details_screen';

  static const referralServicesScreen = '/referral_services_screen';
  static const orderRequestsScreen = '/order_requests';
  static const customerOrdersScreen = '/customer_orders';
  static const customerEngagementScreen = '/customer-engagement';
  static const productEnquiriesScreen = '/product-enquiries';
  static const productEnquiryAnalyticsScreen = '/product-enquiry-analytics';
  static const discoveryConfigurationScreen = '/discovery-configuration';
  static const notificationScreen = '/notification_screen';
  static const reportFeedbackScreen = '/report-feedback';

  static final routes = [
    GetPage(
      name: splashScreen,
      page: () => const SplashScreen(),
      binding: SplashBinding(),
    ),
    // Web entry URLs are handled by the existing splash/link dispatcher.
    GetPage(
      name: '/register',
      page: () => const SplashScreen(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: '/product/:productId',
      page: () => const SplashScreen(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: onboardingScreen,
      page: () => OnboardingScreen(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: loginScreen,
      page: () => LoginScreen(),
      binding: LoginScreenBinding(),
    ),
    GetPage(
      name: registerUser,
      page: () => UserRegistrationPage(),
      binding: UserRegistrationBinding(),
    ),
    GetPage(
      name: createShop,
      page: () => CreateShopScreen(),
      binding: CreateShopBinding(),
    ),
    GetPage(
      name: shopDashboard,
      page: () => ShopDashboardScreen(),
      binding: ShopDashboardBinding(),
    ),
    GetPage(
      name: addProduct,
      page: () => const AddProductScreen(),
      binding: AddProductBinding(),
    ),

    GetPage(
      name: productListScreen,
      page: () => ProductListScreen(),
      binding: ProductListBinding(),
    ),
    GetPage(
      name: collectionManagement,
      page: () => const CollectionManagementScreen(),
      binding: CollectionManagementBinding(),
    ),
    GetPage(
      name: shopkeeperShopTimeScreen,
      page: () => ShopTimingScreen(),
      binding: ShopTimingBinding(),
    ),
    GetPage(
      name: shopkeeperLocationScreen,
      page: () => ShopLocationScreen(),
      binding: ShopLocationBinding(),
    ),
    GetPage(
      name: AppRoutes.shopSettings,
      page: () => const ShopSettingsScreen(),
    ),
    // In GetPages
    GetPage(
      name: AppRoutes.shopGallery,
      page: () => ShopGalleryScreen(),
      binding: ShopGalleryBinding(),
    ),
    GetPage(
      name: AppRoutes.shopInsight,
      page: () => ShopInsightScreen(),
      binding: ShopInsightBinding(),
    ),
    GetPage(name: AppRoutes.userBottomNavBar, page: () => UserBottomNavBar()),
    GetPage(
      name: AppRoutes.customerDashboardScreen,
      page: () => CustomerDashboardScreen(),
      binding: CustomerDashboardBinding(),
    ),
    GetPage(
      name: AppRoutes.customerViewProfile,
      page: () => const CustomerProfileScreen(),
      binding: CustomerProfileBinding(),
    ),
    GetPage(
      name: AppRoutes.customerMapView,
      page: () => const CustomerMapViewScreen(),
      binding: CustomerMapViewBinding(),
    ),
    GetPage(
      name: AppRoutes.customerCategoryProducts,
      page: () => const CategoryWiseProductsScreen(),
      binding: CategoryWiseProductsBinding(),
    ),
    GetPage(
      name: customerCategoryProductsFull,
      page: () => const CategoryProductsFullScreen(),
      binding: CategoryProductsFullBinding(),
    ),
    GetPage(
      name: customersShopDetails, // e.g., '/customers/shop-details'
      page: () {
        final args = Get.arguments;
        // Dashboard cards pass a ShopModel. Only use its ID for the
        // server-side eligibility lookup, never its cached package status.
        final shopId = args is ShopModel
            ? args.shopId
            : (args is String
                ? args
                : (args is Map ? args['shopId']?.toString() : null));
        return CustomerRechargeGate(
          shopId: shopId,
          child: const CustomersShopDetailsScreen(),
        );
      },
      binding: CustomersShopDetailsBinding(), // ← This is the key line
    ),
    GetPage(
      name: customerSettingsScreen,
      page: () => const SettingsViewPage(),
      binding: SettingsBinding(),
    ),
    GetPage(
      name: customerProductDetailsScreen,
      page: () {
        final product = Get.arguments as ProductModel;
        return CustomerRechargeGate(
          shopId: product.shopId,
          productDeleted: product.isDeleted == true,
          child: CustomerProductDetailsScreen(product: product),
        );
      },
      // The details screen owns a tagged per-product controller; registering
      // an untagged duplicate here leaks state across product navigations.
    ),
    GetPage(
      name: customerViewProductScreen,
      page: () => ViewProductsScreen(),
      binding: ViewProductsBinding(),
    ),
    GetPage(
      name: customerChangePasswordScreen,
      page: () => ChangePasswordScreen(),
      binding: ChangePasswordBinding(),
    ),
    GetPage(
      name: userProfileScreen,
      page: () => UserProfileScreen(),
      binding: UserProfileBinding(),
    ),
    GetPage(
      name: updateUserProfile,
      page: () => const UserProfileUpdateScreen(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => UserProfileUpdateController());
      }),
    ),

    GetPage(
      name: notificationScreen,
      page: () => const NotificationScreen(),
      binding: NotificationBinding(),
    ),
    GetPage(
      name: reportFeedbackScreen,
      page: () => const ReportFeedbackScreen(),
      binding: ReportFeedbackBinding(),
    ),

    GetPage(
      name: referralServicesScreen,
      page: () => ReferralServicesScreen(),

      binding: ReferralServicesBinding(),
    ),
    GetPage(
      name: orderRequestsScreen,
      page: () => const OrderRequestsScreen(),
      binding: OrderRequestsBinding(),
    ),
    GetPage(
      name: customerOrdersScreen,
      page: () => const CustomerOrdersScreen(),
    ),
    GetPage(
      name: customerEngagementScreen,
      page: () => const CustomerEngagementScreen(),
      binding: CustomerEngagementBinding(),
    ),
    GetPage(
      name: productEnquiriesScreen,
      page: () => const ProductEnquiriesScreen(),
      binding: ProductEnquiriesBinding(),
    ),
    GetPage(
      name: productEnquiryAnalyticsScreen,
      page: () => const ProductEnquiryAnalyticsScreen(),
      binding: ProductEnquiryAnalyticsBinding(),
    ),
    GetPage(
      name: discoveryConfigurationScreen,
      page: () => const DiscoveryConfigurationScreen(),
      binding: DiscoveryConfigurationBinding(),
    ),
  ];
}
