import 'package:get/get.dart';
import '../../../data/models/discovery_configuration_model.dart';
import '../../../data/services/discovery_configuration_service.dart';

class DiscoveryConfigurationController extends GetxController {
  late final DiscoveryConfigurationService service;
  final RxList<DiscoverySectionConfiguration> sections = <DiscoverySectionConfiguration>[].obs;
  final RxBool saving = false.obs;
  final RxBool city = true.obs;
  final RxBool state = true.obs;
  final RxBool national = true.obs;
  final RxInt initialProductLoadLimit = 20.obs;

  @override
  void onInit() {
    super.onInit();
    service = Get.isRegistered<DiscoveryConfigurationService>()
        ? Get.find<DiscoveryConfigurationService>()
        : Get.put(DiscoveryConfigurationService(), permanent: true);
    service.init();
    _watch = ever(service.configuration, _load);
    _load(service.configuration.value);
  }

  Worker? _watch;
  @override
  void onClose(){
    _watch?.dispose();
    super.onClose();
  }

  void _load(DiscoveryConfiguration config) {
    sections.assignAll([...config.sections]..sort((a,b)=>a.order.compareTo(b.order)));
    city.value = config.enableCityReach;
    state.value = config.enableStateReach;
    national.value = config.enableNationalReach;
    initialProductLoadLimit.value = config.initialProductLoadLimit;
  }

  void toggle(int index, bool value) => sections[index] = sections[index].copyWith(enabled: value);
  void setLimit(int index, double value) => sections[index] = sections[index].copyWith(productLimit: value.round());
  void setInitialProductLoadLimit(double value) =>
      initialProductLoadLimit.value = value.round().clamp(5, 100).toInt();
  void move(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex--;
    final item = sections.removeAt(oldIndex);
    sections.insert(newIndex, item);
    for (var i=0;i<sections.length;i++) sections[i] = sections[i].copyWith(order: i);
  }

  Future<void> save() async {
    try {
      saving.value = true;
      final current = service.configuration.value;
      await service.save(DiscoveryConfiguration(
        sections: sections.toList(),
        weights: current.weights,
        initialProductLoadLimit: initialProductLoadLimit.value,
        defaultRadiusKm: current.defaultRadiusKm,
        enableCityReach: city.value,
        enableStateReach: state.value,
        enableNationalReach: national.value,
      ));
      Get.snackbar('Saved', 'Homepage discovery configuration updated');
    } catch (e) {
      Get.snackbar('Could not save', '$e');
    } finally {
      saving.value = false;
    }
  }
}
