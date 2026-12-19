import 'package:get/get.dart';
import 'discovery_configuration_controller.dart';
class DiscoveryConfigurationBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => DiscoveryConfigurationController());
}
