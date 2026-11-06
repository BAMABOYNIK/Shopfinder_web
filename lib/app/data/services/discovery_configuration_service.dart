import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../models/discovery_configuration_model.dart';

class DiscoveryConfigurationService extends GetxService {
  DiscoveryConfigurationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;
  final Rx<DiscoveryConfiguration> configuration =
      DiscoveryConfiguration.defaults().obs;
  final RxBool isLoaded = false.obs;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  Completer<void>? _firstSnapshot;

  DocumentReference<Map<String, dynamic>> get _reference =>
      _firestore.collection('appSettings').doc('productDiscovery');

  Future<DiscoveryConfigurationService> init() async {
    if (_subscription == null) {
      _firstSnapshot = Completer<void>();
      _subscription = _reference.snapshots().listen(
        (snapshot) {
          configuration.value = DiscoveryConfiguration.fromMap(snapshot.data());
          isLoaded.value = true;
          if (_firstSnapshot?.isCompleted == false) {
            _firstSnapshot!.complete();
          }
        },
        onError: (_) {
          isLoaded.value = true;
          if (_firstSnapshot?.isCompleted == false) {
            _firstSnapshot!.complete();
          }
        },
      );
    }

    if (!isLoaded.value && _firstSnapshot != null) {
      try {
        await _firstSnapshot!.future.timeout(const Duration(seconds: 2));
      } on TimeoutException {
        // Keep the production-safe default (20) when configuration is offline.
        isLoaded.value = true;
      }
    }
    return this;
  }

  Future<void> save(DiscoveryConfiguration value) async {
    await _reference.set({
      ...value.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
