import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../routes/app_routes.dart';
import '../../../data/services/product_deep_link_service.dart';
import '../../../widgets/three_press_exit_scope.dart';
import 'customer_chrome_controller.dart';
import '../home_introduction/home_introduction_overlay.dart';
import '../home_introduction/shop_invitation_overlay.dart';

class UserBottomNavBar extends StatefulWidget {
  const UserBottomNavBar({super.key});

  @override
  State<UserBottomNavBar> createState() => _UserBottomNavBarState();
}

class _UserBottomNavBarState extends State<UserBottomNavBar> {
  int _currentIndex = 0;
  late final CustomerChromeController _chromeController;
  late final bool _ownsChromeController;

  final List<String> _routes = [
    AppRoutes.customerDashboardScreen,
    AppRoutes.customerViewProductScreen,
    AppRoutes.customerCategoryProducts,
    AppRoutes.customerMapView,
    AppRoutes.customerViewProfile,
  ];

  @override
  void initState() {
    super.initState();
    _ownsChromeController = !Get.isRegistered<CustomerChromeController>();
    _chromeController = _ownsChromeController
        ? Get.put(CustomerChromeController())
        : Get.find<CustomerChromeController>();
    _chromeController.disableBottomNavigationAutoHide();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      ProductDeepLinkService.setDashboardReady(true);
      if (await ProductDeepLinkService.openPendingProduct()) {
        if (mounted) {
          ProductDeepLinkService.finishDashboardChecks(openedProduct: true);
        }
        return;
      }

      if (!mounted) return;

      // The shop invitation is strictly the next step after the first-time
      // introduction has been completed and the policies accepted.
      // The invitation itself waits 4 seconds and records its own seen flag.
      final completedIntro = await HomeIntroductionOverlay.show(context);
      if (!mounted) return;
      if (completedIntro) {
        await ShopInvitationOverlay.showIfEligible(
          context,
          onInteresting: () {
            if (mounted) _selectTab(4);
          },
        );
      }
      if (mounted) ProductDeepLinkService.finishDashboardChecks();
    });
  }

  @override
  void dispose() {
    ProductDeepLinkService.setDashboardReady(false);
    if (_ownsChromeController &&
        Get.isRegistered<CustomerChromeController>()) {
      Get.delete<CustomerChromeController>();
    }
    super.dispose();
  }

  void _selectTab(int index) {
    if (_currentIndex == index) {
      _chromeController.recordActivity();
      return;
    }

    setState(() => _currentIndex = index);
    if (index == 1) {
      _chromeController.enableBottomNavigationAutoHide();
    } else {
      _chromeController.disableBottomNavigationAutoHide();
    }
  }

  // ────────────────────────────────────────────────
  // Back navigation on the root screen uses the guarded three-press flow.
  // ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      maintainBottomViewPadding: true,
      bottom: true,
      top: false,
      child: ThreePressExitScope(
        // ────────────────────────────────────────────────
        // Other tabs return to Home before the exit sequence can begin.
        // ────────────────────────────────────────────────
        shouldHandleBack: () {
          if (_currentIndex != 0) {
            _selectTab(0);
            return false;
          }
          return true;
        },
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _chromeController.recordActivity(),
          onPointerMove: (_) => _chromeController.recordActivity(),
          onPointerSignal: (_) => _chromeController.recordActivity(),
          child: Scaffold(
            extendBody: true,
            body: GetRouterOutlet(initialRoute: _routes[_currentIndex]),
            bottomNavigationBar: Obx(
              () => ClipRect(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _chromeController.bottomNavigationVisible.value
                      ? Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Container(
                            height: 70,
                            decoration: BoxDecoration(
                              gradient: AppColors.mainGradient,
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(25)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 10,
                                  offset: const Offset(0, -4),
                                ),
                              ],
                            ),
                            child: BottomNavigationBar(
                              currentIndex: _currentIndex,
                              onTap: _selectTab,
                              type: BottomNavigationBarType.fixed,
                              backgroundColor: Colors.transparent,
                              elevation: 0,
                              selectedItemColor: AppColors.white,
                              unselectedItemColor: Colors.white70,
                              selectedLabelStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              unselectedLabelStyle:
                                  const TextStyle(fontSize: 11),
                              items: const [
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.home),
                                  label: 'Home',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.local_offer_sharp),
                                  label: 'Offers',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.production_quantity_limits),
                                  label: 'Products',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.location_on),
                                  label: 'Map',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.person),
                                  label: 'Profile',
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox(width: double.infinity, height: 0),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
