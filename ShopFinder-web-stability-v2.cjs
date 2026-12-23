#!/usr/bin/env node
'use strict';
// Run from the Flutter project root with Node.js 18+. Preview with --dry-run.
const fs=require('node:fs'), path=require('node:path');
const hash=s=>require('node:crypto').createHash('sha256').update(s).digest('hex');
const changes={
 "lib/app/bootstrap/app_bootstrap.dart": [
  "45960290a3e3dc3084bbeab28c428bb452eea47812b0d9616cee3684da2fda5b",
  "e197cf3cacee246744cf87f07d1267d13a42b93dfd08b80a23cf1f6b66ea317b",
  [
   [
    17,
    9,
    [
     "    installErrorHandlers();"
    ]
   ],
   [
    14,
    0,
    [
     "  /// Route otherwise unhandled platform errors through Flutter's existing",
     "  /// reporting pipeline. Preserve any handler installed by the host.",
     "  static void installErrorHandlers() {",
     "    PlatformDispatcher.instance.onError ??= (error, stack) {",
     "      FlutterError.reportError(FlutterErrorDetails(",
     "        exception: error,",
     "        stack: stack,",
     "        library: 'uncaught asynchronous error',",
     "      ));",
     "      return true;",
     "    };",
     "  }",
     ""
    ]
   ]
  ]
 ],
 "lib/app/data/models/user_model.dart": [
  "75cbb52980c81ab027cee4ef9ed7b7ff8be6e7bb0e7b46578e8f1f753c81a1aa",
  "e4f3269ea4273e67f8cd24ed1b2f15b25b41baf4228b36ce6a067b57a116f572",
  [
   [
    55,
    1,
    [
     "    shopId: map['shopId'] is String && validDocumentId(map['shopId'])",
     "        ? map['shopId'] as String",
     "        : null,"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/customer_engagement_service.dart": [
  "b8724be7fce17ddab826cc70cc047286f8c5b2db661ba1dde5ef65552d6da7f2",
  "dd7792630d99c382334a511e5b56666c8010f7b1e48c057ef971d911b0d00730",
  [
   [
    221,
    0,
    [
     "    requireDocumentId(shopId);"
    ]
   ],
   [
    175,
    1,
    [
     "    if (!validDocumentId(shopId)) throw ArgumentError('Shop ID is required.');"
    ]
   ],
   [
    156,
    1,
    [
     "    final doc = ref.doc(requireDocumentId(shop.shopId));"
    ]
   ],
   [
    136,
    0,
    [
     "    if (!validDocumentId(product.productId)) return;"
    ]
   ],
   [
    90,
    1,
    [
     "    if (!validDocumentId(productId)) {"
    ]
   ],
   [
    76,
    1,
    [
     "    if (ref == null || !validDocumentId(shopId)) return false;"
    ]
   ],
   [
    44,
    0,
    [
     "    if (!validDocumentId(uid) || uid != _uid) return Stream.value(<String>[]);"
    ]
   ],
   [
    20,
    1,
    [
     "    if (uid == null || !validDocumentId(uid)) return null;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/firebase_auth_service.dart": [
  "56b6f716433aaffabaa4bec17fb3a3af28384d8e9d2d83b39133e718e9bd3186",
  "41a81dde04fa8fd892ba1410793137583168f0eebc86fdd1608e3060d1f369b1",
  [
   [
    226,
    1,
    [
     "      return UserModel.fromMap({...data, 'userId': snapshot.id});"
    ]
   ],
   [
    207,
    0,
    [
     "    if (!validDocumentId(uid)) return null;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/firestore_service.dart": [
  "6f606a56b1143e47efe0ff566ce39668a8b26009f7e840665d3b9264c45e3466",
  "137f2534b8de2af732d6fb852ee6533147c086ab1b2445758914413dd6e1dfe0",
  [
   [
    606,
    1,
    [
     "      final ref = _db.collection('products').doc(requireDocumentId(id));"
    ]
   ],
   [
    588,
    1,
    [
     "      await _db.collection('products').doc(requireDocumentId(productId)).update({"
    ]
   ],
   [
    576,
    1,
    [
     "      final ref = _db.collection('products').doc(requireDocumentId(id));"
    ]
   ],
   [
    561,
    1,
    [
     "      await _db.collection('products').doc(requireDocumentId(productId)).update({"
    ]
   ],
   [
    550,
    1,
    [
     "      await _db.collection(\"products\").doc(requireDocumentId(productId)).update({"
    ]
   ],
   [
    542,
    1,
    [
     "      await _db.collection(\"products\").doc(requireDocumentId(productId)).update(normalizedData);"
    ]
   ],
   [
    494,
    1,
    [
     "    final ids = shopIds.where(validDocumentId).toSet().toList();"
    ]
   ],
   [
    458,
    1,
    [
     "    final ids = productIds.where(validDocumentId).toSet().toList();"
    ]
   ],
   [
    306,
    1,
    [
     "    final doc = await _db.collection('shops').doc(requireDocumentId(id)).get("
    ]
   ],
   [
    303,
    1,
    [
     "    if (!validDocumentId(id)) return false;"
    ]
   ],
   [
    278,
    1,
    [
     "      await _db.collection(\"shops\").doc(requireDocumentId(shopId)).update({\"is_deleted\": true});"
    ]
   ],
   [
    270,
    1,
    [
     "      await _db.collection(\"shops\").doc(requireDocumentId(shopId)).update(data);"
    ]
   ],
   [
    216,
    1,
    [
     "          await _db.collection(\"shops\").doc(requireDocumentId(shopId)).get();"
    ]
   ],
   [
    214,
    0,
    [
     "    if (!validDocumentId(shopId)) return null;"
    ]
   ],
   [
    204,
    1,
    [
     "      await _db.collection(\"shops\").doc(requireDocumentId(shop.shopId)).set({"
    ]
   ],
   [
    174,
    1,
    [
     "          .doc(requireDocumentId(category.categoryId))"
    ]
   ],
   [
    161,
    1,
    [
     "      await _db.collection(\"users\").doc(requireDocumentId(userId)).update({\"is_deleted\": true});"
    ]
   ],
   [
    153,
    1,
    [
     "      await _db.collection(\"users\").doc(requireDocumentId(userId)).update(data);"
    ]
   ],
   [
    145,
    1,
    [
     "      return UserModel.fromMap({",
     "        ...(snapshot.data() as Map<String, dynamic>),",
     "        'userId': snapshot.id,",
     "      });"
    ]
   ],
   [
    141,
    1,
    [
     "          await _db.collection(\"users\").doc(requireDocumentId(userId)).get();"
    ]
   ],
   [
    139,
    0,
    [
     "    if (!validDocumentId(userId)) return null;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/product_video_service.dart": [
  "4dfe9a4446069162fa6f35abbc95d4797ad0c280583c71a78ac1fd47c91a85c7",
  "4c812eb741d009bba2118903a85cd6653dc1c217baf9dd356bef4333206e148e",
  [
   [
    33,
    1,
    [
     "              .doc(packageId)"
    ]
   ],
   [
    29,
    1,
    [
     "    final packageId = data['activePackageId'];",
     "    if (limit == 0 && packageId is String && validDocumentId(packageId)) {"
    ]
   ],
   [
    26,
    0,
    [
     "    if (!validDocumentId(shopId)) return const ProductVideoQuota(0, 0);"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/shop_collection_service.dart": [
  "060c42981120371fe2f4716fd76023e20816f991ee770f567d0753935df9d9ce",
  "a0938a6281fa81921c0d93686f2ddd9f2548fb59f352dd27b2d863e96c78c130",
  [
   [
    172,
    1,
    [
     "    await _collectionRef(shopId).doc(requireDocumentId(collection.collectionId)).update({"
    ]
   ],
   [
    115,
    1,
    [
     "    final current = await _collectionRef(shopId).doc(requireDocumentId(collectionId)).get();"
    ]
   ],
   [
    60,
    1,
    [
     "            await _collectionRef(shopId).doc(requireDocumentId(parentParentId)).get();"
    ]
   ],
   [
    45,
    1,
    [
     "      final parent = await _collectionRef(shopId).doc(requireDocumentId(parentCollectionId)).get();"
    ]
   ],
   [
    25,
    0,
    [
     "    if (!validDocumentId(shopId)) return <ShopCollectionModel>[];"
    ]
   ],
   [
    15,
    0,
    [
     "    if (!validDocumentId(shopId)) return Stream.value(<ShopCollectionModel>[]);"
    ]
   ],
   [
    11,
    1,
    [
     "    return _db.collection('shops').doc(requireDocumentId(shopId)).collection('productCollections');"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/user_global.dart": [
  "0f73635b805705fd6a6f514bbfa82bf4588a2c0f6739be73a6fcf7855183adce",
  "b0aa454c31436955336a5090b74c6921fc68a42cdf931fe3c38bca4dd21303ec",
  [
   [
    123,
    1,
    [
     "  void updateShopId(String? value) => _shopId = validDocumentId(value) ? value : null;"
    ]
   ],
   [
    95,
    1,
    [
     "    updateShopId(user.shopId);"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/auth/login_screen/login_screen.dart": [
  "74995cb287e9fa5fb857bd84e4a9a45a97793714b09973494a4a84dd8ee5879a",
  "8e7f2249dbb7be8ca40e6a5e747c97f3a8147581ffa424cae527474cfaa80d71",
  [
   [
    427,
    2,
    []
   ],
   [
    419,
    7,
    [
     "                      if (controller.isLoading.value) return;",
     "                      controller.isLoading.value = true;",
     "                      final signedOut = await SessionSignOut.run();",
     "                      if (!mounted) return;",
     "                      controller.isLoading.value = false;",
     "                      if (!signedOut) {",
     "                        Get.snackbar('Sign out failed', 'Please try again.');",
     "                        return;",
     "                      }"
    ]
   ],
   [
    10,
    5,
    [
     "class LoginScreen extends StatefulWidget {",
     "  const LoginScreen({super.key});",
     "",
     "  @override",
     "  State<LoginScreen> createState() => _LoginScreenState();",
     "}",
     "",
     "class _LoginScreenState",
     "    extends FormControllerState<LoginScreen, LoginScreenController> {",
     "  @override",
     "  LoginScreenController createController() => LoginScreenController();"
    ]
   ],
   [
    4,
    2,
    []
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/data/services/session_sign_out.dart';",
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/auth/login_screen/login_screen_controller.dart": [
  "ccd1dbd3615194cd35e417276631c5163466cf0609d9bc4558e893f77510d19b",
  "e3533104af0cd3ab0ce8b6f20f09c474dc3a0e63e833ae263bead0f5c0a87290",
  [
   [
    141,
    0,
    [
     "    if (isClosed || isLoading.value) return;"
    ]
   ],
   [
    136,
    0,
    [
     "    if (isClosed) return;"
    ]
   ],
   [
    126,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    113,
    0,
    [
     "    if (isClosed) return;"
    ]
   ],
   [
    109,
    0,
    [
     "    if (isClosed || isLoading.value) return;",
     "    isLoading.value = true;",
     "    try {",
     "      await _googleLogin(isShopkeeper);",
     "    } catch (_) {",
     "      if (!isClosed) Get.snackbar('Sign in failed', 'Please try again.');",
     "    } finally {",
     "      if (!isClosed) isLoading.value = false;",
     "    }",
     "  }",
     "",
     "  Future<void> _googleLogin(bool isShopkeeper) async {"
    ]
   ],
   [
    104,
    1,
    [
     "      if (!isClosed) isLoading.value = false;"
    ]
   ],
   [
    97,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    94,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    76,
    0,
    [
     "        if (isClosed) return;"
    ]
   ],
   [
    64,
    0,
    [
     "        if (isClosed) return;"
    ]
   ],
   [
    57,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    48,
    0,
    [
     "    if (isClosed || isLoading.value) return;"
    ]
   ]
  ]
 ],
 "lib/app/modules/auth/user_profile_update_screen/user_profile_update_controller.dart": [
  "498684101623726629255b1f6716545b31e0be341ce86c544ff973dda9a23008",
  "22c277a436469a46aa2dae513ab3a76bce2a5857250307a277d8a07f299cd003",
  [
   [
    189,
    0,
    [
     "      if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;"
    ]
   ],
   [
    174,
    1,
    [
     "      await firestoreService.updateUser(uid, updatedData);",
     "      if (isClosed || uid != user.userId) return;"
    ]
   ],
   [
    157,
    0,
    [
     "      if (isClosed || uid != user.userId) return;"
    ]
   ],
   [
    128,
    1,
    [
     "    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;",
     "    final uid = user.userId;",
     "    if (!validDocumentId(uid)) {",
     "      Get.snackbar('Sign in required', 'Please sign in to update your profile.');",
     "      return;",
     "    }"
    ]
   ],
   [
    121,
    1,
    [
     "    if (!isClosed && picked != null) {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/auth/user_registration_screen/user_registration_controller.dart": [
  "8425514efc8c5f84aec3f2047221363c65aff099eea9c68b9ac50c00174368cb",
  "75c0240b2280ba973f70c2b014456090075752a0b01b12044b16f29345ad8080",
  [
   [
    92,
    1,
    [
     "    if (isClosed || validationVersion != _referralValidationVersion ||"
    ]
   ],
   [
    64,
    1,
    [
     "    if (!isClosed && picked != null) {"
    ]
   ]
  ]
 ],
 "lib/app/modules/auth/user_registration_screen/user_registration_page.dart": [
  "7e1566f8c569534f844d41c68abaef7c9a31fb078fe978e0d15d0c1dd3c7ed05",
  "62947810ebb9aa0fc4af617f63a4651f1b184145d58a168d705572aebc8367d2",
  [
   [
    22,
    0,
    [
     "      if (!context.mounted || controller.isClosed) return;"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/change_password_screen/change_password_controller.dart": [
  "88d8269be49564cdf7b2b343958260e49bc8f7984a54c9055aa9876f34fa9347",
  "7436c865fdb5cccdb5d1197afd23c745ba417814b416bb73b5a1476ac7ae61b8",
  [
   [
    97,
    0,
    [
     "      ShopGlobal.instance.clear();"
    ]
   ],
   [
    96,
    0,
    [
     "      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;"
    ]
   ],
   [
    91,
    3,
    [
     "      if (!isClosed) {",
     "        oldPasswordController.clear();",
     "        newPasswordController.clear();",
     "        confirmPasswordController.clear();",
     "      }"
    ]
   ],
   [
    78,
    0,
    [
     "      if (isClosed || FirebaseAuth.instance.currentUser?.uid != user.uid) return;"
    ]
   ],
   [
    67,
    0,
    [
     "      if (user.email == null) {",
     "        Get.snackbar('Unavailable', 'An email account is required.');",
     "        return;",
     "      }"
    ]
   ],
   [
    55,
    1,
    [
     "    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/data/services/shop_global.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/customer_product_details_screen/customer_product_details_screen.dart": [
  "be013c0600311ad22ff5f6e7c2407960d099cc15b21d961008032482e3541274",
  "1d0aabd2afc869825e623ef3c3ca4e36b45ceb49eebe0c65fcd617d9a9921249",
  [
   [
    20233,
    3,
    [
     ""
    ]
   ],
   [
    20174,
    1,
    [
     "                              if (!sheetContext.mounted || ModalRoute.of(sheetContext)?.isCurrent != true) return;"
    ]
   ],
   [
    20171,
    1,
    [
     "                                message: message,"
    ]
   ],
   [
    20166,
    1,
    [
     "                                message: message,"
    ]
   ],
   [
    20134,
    1,
    [
     "                          key: ValueKey(messageRevision),",
     "                          onChanged: (value) => message = value,"
    ]
   ],
   [
    20058,
    1,
    [
     "                                    message = '';",
     "                                    messageRevision++;"
    ]
   ],
   [
    20045,
    1,
    [
     "                                    message = '';",
     "                                    messageRevision++;"
    ]
   ],
   [
    19956,
    4,
    [
     "    var message = '';",
     "    var messageRevision = 0;",
     "",
     "    await showModalBottomSheet<void>("
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/customer_profile_view/customer_profile_controller.dart": [
  "354a45990c01306f4c87adf128105c7703c6b77dd91f8f76ca9ac2c1e77bf64b",
  "ddeb9807680cfe3d38f67f316e8704e4a495fde9972df51b6393797768e83e3b",
  [
   [
    109,
    2,
    [
     "          } else {",
     "            Get.snackbar('Sign out failed', 'Please try again.');",
     "          }",
     "        } finally {",
     "          _signingOut = false;",
     "        }"
    ]
   ],
   [
    96,
    12,
    [
     "        if (_signingOut) return;",
     "        _signingOut = true;",
     "        try {",
     "          if (await SessionSignOut.run()) {"
    ]
   ],
   [
    86,
    0,
    [
     "    if (_signingOut || Get.isDialogOpen == true) return;"
    ]
   ],
   [
    85,
    0,
    [
     "  bool _signingOut = false;",
     ""
    ]
   ],
   [
    56,
    2,
    [
     "    if (UserGlobal.instance.shopId == null) {"
    ]
   ],
   [
    5,
    2,
    [
     "import '../../../data/services/session_sign_out.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/redeem_request_screen/redeem_request_controller.dart": [
  "c83758d74e50a35beaffecb812b688e046e38411c05a851b428015e96c394a62",
  "dad47193aa81482d4db7ea4ab9a155a908c56e36ed4b259ccf0f0a5da33c9235",
  [
   [
    157,
    0,
    [
     "    _wallet?.cancel();"
    ]
   ],
   [
    126,
    1,
    [
     "      if (!_active) return;",
     "      // A refresh failure must not make a completed withdrawal look failed.",
     "      try {",
     "        await _fetchMonthlyRedeemCount();",
     "      } catch (_) {",
     "        if (_active) monthlyRedeemCount.value++;",
     "      }",
     "      if (!_active) return;"
    ]
   ],
   [
    120,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    68,
    1,
    [
     "    if (!_active || isLoading.value || !canRequestRedeem) return;"
    ]
   ],
   [
    61,
    1,
    [
     "    if (_active) monthlyRedeemCount.value = snapshot.docs.length;"
    ]
   ],
   [
    47,
    0,
    [
     "    }, onError: (Object error) {",
     "      if (_active) walletBalance.value = 0;"
    ]
   ],
   [
    40,
    1,
    [
     "      if (_active && snapshot.exists) {"
    ]
   ],
   [
    35,
    1,
    [
     "    _wallet = FirebaseFirestore.instance"
    ]
   ],
   [
    31,
    1,
    [
     "    _fetchMonthlyRedeemCount().catchError((Object error) {",
     "      if (_active) AppHelpers.showError(message: 'Unable to load request history.');",
     "    });"
    ]
   ],
   [
    30,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    9,
    1,
    [
     "  final String currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';",
     "  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _wallet;",
     "  bool get _active => !isClosed && validDocumentId(currentUserUid) &&",
     "      currentUserUid == FirebaseAuth.instance.currentUser?.uid;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'dart:async';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/referral_services_screen/referral_services_controller.dart": [
  "99ce09a20ad94b1d1a56110ea6fdd43a2900949c7005eab70f04bb0dab56391e",
  "2f55ac92c98360fe5af29d894c21d45750440558fc86e536f59f9a22ef534b28",
  [
   [
    225,
    0,
    [
     "    if (isClosed || !validDocumentId(currentUserUid)) return;"
    ]
   ],
   [
    158,
    0,
    [
     "        }, onError: (Object error) {",
     "          if (!isClosed) historyError.value = true;"
    ]
   ],
   [
    95,
    2,
    [
     "    referralHasShop.value = validDocumentId(shopId);",
     "    if (!validDocumentId(shopId)) {"
    ]
   ],
   [
    51,
    0,
    [
     "    if (!validDocumentId(currentUserUid)) {",
     "      _setReferralCode('');",
     "      historyBusy.value = false;",
     "      return;",
     "    }"
    ]
   ],
   [
    17,
    1,
    [
     "  final String currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/referral_services_screen/referral_services_screen.dart": [
  "35adaee25193365f60e5eb7d9cc894262ae56baa7a9653814791a73b2ff38549",
  "6ef23327db14f094883b1779fec47acf22e255ba5d94f275d956fc24f3610bbb",
  [
   [
    1074,
    0,
    [
     "    if (!validDocumentId(controller.currentUserUid)) {",
     "      return Scaffold(",
     "        appBar: AppBar(title: const Text('Referral Services')),",
     "        body: const Center(child: Text('Sign in to view your referrals.')),",
     "      );",
     "    }"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/wallet_debit/wallet_debit_controller.dart": [
  "cd34113b941ecab5171cf38702f7518eec7e1bbd6d0b6fe36d30f19baeb67b47",
  "6dc0005b86dc5c5ef0d3877bf3ca21e0134ca25a5968cbde9982208da8911eeb",
  [
   [
    334,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    303,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    268,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    254,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    222,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    170,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    119,
    1,
    [
     "    }, onError: _onWalletError);"
    ]
   ],
   [
    90,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    79,
    1,
    [
     "    }, onError: _onWalletError);"
    ]
   ],
   [
    70,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    61,
    1,
    [
     "    }, onError: _onWalletError);"
    ]
   ],
   [
    55,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    47,
    0,
    [
     "  }",
     "",
     "  void _onWalletError(Object error) {",
     "    if (!_active) return;",
     "    availableBalance.value = 0;",
     "    Get.snackbar('Wallet unavailable', 'Close and reopen the wallet to retry.');"
    ]
   ],
   [
    44,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    9,
    1,
    [
     "  final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';",
     "  bool get _active => !isClosed && validDocumentId(uid) &&",
     "      FirebaseAuth.instance.currentUser?.uid == uid;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/wallet_debit/wallet_withdraw_sheet.dart": [
  "870f8e71fe2a5557347cbf63e3c8dc6bec4ec315a2f5a16a8fddf184cc375865",
  "9fe49b7fc1a93c012ba89a039a2c2660de817c53c93cbbfa5064fc9decd76864",
  [
   [
    338,
    1,
    [
     ""
    ]
   ],
   [
    337,
    0,
    [
     "  State<WalletWithdrawSheet> createState() => _WalletWithdrawSheetState();",
     "}",
     "",
     "class _WalletWithdrawSheetState",
     "    extends FormControllerState<WalletWithdrawSheet, WalletDebitController> {",
     "  @override",
     "  WalletDebitController createController() => WalletDebitController();",
     "",
     "  @override"
    ]
   ],
   [
    308,
    3,
    [
     "    if (Get.isBottomSheetOpen == true) return;"
    ]
   ],
   [
    304,
    1,
    [
     "class WalletWithdrawSheet extends StatefulWidget {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/wallet_debit2/wallet_debit_controller.dart": [
  "c6373e0686293907e560cb92bc18933b540115669814b2a874b496063129d811",
  "1d38d4a12d6855e6bc536e5e622fb03acccae37304e3920f8726f49d0f044a28",
  [
   [
    541,
    0,
    [
     "    _wallet?.cancel();",
     "    _settings?.cancel();",
     "    _methods?.cancel();"
    ]
   ],
   [
    511,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    448,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    423,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    331,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    222,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    179,
    1,
    [
     "    _methods = FirebaseFirestore.instance"
    ]
   ],
   [
    166,
    1,
    [
     "    _settings = FirebaseFirestore.instance"
    ]
   ],
   [
    156,
    1,
    [
     "    _wallet = FirebaseFirestore.instance.collection('users').doc(uid).snapshots().listen((doc) {"
    ]
   ],
   [
    150,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    122,
    1,
    [
     "  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';",
     "  StreamSubscription? _wallet, _settings, _methods;",
     "  bool get _active => !isClosed && validDocumentId(uid) &&",
     "      FirebaseAuth.instance.currentUser?.uid == uid;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';",
     "import 'dart:async';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/wallet_debit2/wallet_withdraw_sheet.dart": [
  "99b1d84595ea67869013afbe79306e05e4d08f06d0d2634df600d26319565fa6",
  "df36cd9e0f5ad2ec2d028947a24662e90b4b1017210a2eaa7e9b473d27e5360b",
  [
   [
    113,
    1,
    [
     "    final c = controller;"
    ]
   ],
   [
    112,
    0,
    [
     "  State<WalletWithdrawShee> createState() => _WalletWithdrawSheeState();",
     "}",
     "",
     "class _WalletWithdrawSheeState",
     "    extends FormControllerState<WalletWithdrawShee, WalletDebitControlle> {",
     "  @override",
     "  WalletDebitControlle createController() => WalletDebitControlle();",
     "",
     "  @override"
    ]
   ],
   [
    97,
    1,
    [
     "class WalletWithdrawShee extends StatefulWidget {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shop_recharge/recharge_page.dart": [
  "fef7090d3787626bc21484390ba694d075c64b2cf9a3d02b50e580d5a68ae3e5",
  "c037b110c91971e7000e82c6c17144b2856927dede05f3bc5cecdf890347f3e2",
  [
   [
    606,
    0,
    [
     "                      }",
     "",
     "                      if (snapshot.hasError) {",
     "                        return _buildEmptyCard(",
     "                          icon: Icons.cloud_off,",
     "                          text: 'Unable to load recharge history',",
     "                          subtitle: 'Check your connection and reopen this page.',",
     "                        );"
    ]
   ],
   [
    515,
    1,
    [
     "                            ...limits"
    ]
   ],
   [
    492,
    1,
    [
     "                      if (limits.isNotEmpty)"
    ]
   ],
   [
    474,
    1,
    [
     "                              _count(packageSnapshot.data?.data()?['videoLimit']);"
    ]
   ],
   [
    472,
    1,
    [
     "                          final storedLimit = _count(data['videoLimit']);"
    ]
   ],
   [
    465,
    1,
    [
     "                      if (validDocumentId(activePackageId))"
    ]
   ],
   [
    457,
    1,
    [
     "                            '${limits.length}',"
    ]
   ],
   [
    436,
    1,
    [
     "                            data['packageStartDate'] is Timestamp"
    ]
   ],
   [
    357,
    1,
    [
     "                          if (data['packageExpiryDate'] is Timestamp && isActive)"
    ]
   ],
   [
    265,
    1,
    [
     "              final rawId = data['activePackageId'];",
     "              final activePackageId = rawId is String ? rawId.trim() : '';",
     "              final rawLimits = data['categoryLimits'];",
     "              final limits = rawLimits is Map<String, dynamic>",
     "                  ? rawLimits",
     "                  : const <String, dynamic>{};"
    ]
   ],
   [
    256,
    0,
    [
     "              if (snapshot.hasError) {",
     "                return _buildEmptyCard(",
     "                  icon: Icons.cloud_off,",
     "                  text: 'Unable to load subscription',",
     "                  subtitle: 'Check your connection and reopen this page.',",
     "                );",
     "              }",
     ""
    ]
   ],
   [
    59,
    0,
    [
     "    if (!validDocumentId(shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    13,
    0,
    [
     "",
     "  static int _count(Object? value) {",
     "    if (value is num && value.isFinite) return value.toInt();",
     "    return int.tryParse(value?.toString() ?? '') ?? 0;",
     "  }"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/add_product/add_product_controller.dart": [
  "57813a1cdd7238892a21625a1da4967fb8258d514291beb5c115ec936cc8dab2",
  "785e829ec1d01bf7b01fd858f1dd2d868f17f5bc746f4e5c5b2488a7b989700b",
  [
   [
    937,
    5,
    [
     "    for (final field in _ownedFields) {",
     "      field.dispose();",
     "    }",
     "    _ownedFields.clear();",
     "    super.onClose();"
    ]
   ],
   [
    906,
    22,
    [
     "  void onClose() {"
    ]
   ],
   [
    886,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    885,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    843,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    838,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    834,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    829,
    1,
    [
     "        if (!await _canCreateAnotherProduct() || !_activeShop) return;"
    ]
   ],
   [
    816,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    815,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    782,
    0,
    [
     "        if (!_activeShop) return;"
    ]
   ],
   [
    779,
    0,
    [
     "          if (!_activeShop) return;"
    ]
   ],
   [
    762,
    1,
    [
     "      if (!await _validateVideoBeforeSubmit() || !_activeShop) return;"
    ]
   ],
   [
    748,
    1,
    [
     "    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;",
     "    if (!_activeShop || (isEditMode.value && !validDocumentId(productId))) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your shop and try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    733,
    0,
    [
     "      if (!_activeShop) return;"
    ]
   ],
   [
    732,
    0,
    [
     "      if (!_activeShop) return;"
    ]
   ],
   [
    690,
    0,
    [
     "      if (!_activeShop) return;"
    ]
   ],
   [
    686,
    0,
    [
     "      if (!_activeShop) return;"
    ]
   ],
   [
    680,
    1,
    [
     "      if (!_activeShop) return;"
    ]
   ],
   [
    676,
    1,
    [
     "      if (!await _validateVideoBeforeSubmit() || !_activeShop) return;"
    ]
   ],
   [
    662,
    2,
    [
     "    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;",
     "    if (!_activeShop || (isEditMode.value && !validDocumentId(productId))) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your shop and try again.');",
     "      return;",
     "    }",
     "    if (!await _canCreateAnotherProduct() || !_activeShop) return;"
    ]
   ],
   [
    493,
    1,
    [
     "        categorySpecific[field] = newAttributeField();"
    ]
   ],
   [
    316,
    1,
    [
     "    if (!_activeShop) return;"
    ]
   ],
   [
    307,
    1,
    [
     "        categorySpecific[field] = newAttributeField();"
    ]
   ],
   [
    234,
    0,
    [
     "      if (!_activeShop) return false;"
    ]
   ],
   [
    223,
    1,
    [
     "    if (!_activeShop) return false;"
    ]
   ],
   [
    170,
    0,
    [
     "    if (!_activeShop || !validDocumentId(savedProductId)) return false;"
    ]
   ],
   [
    152,
    1,
    [
     "    if (!_activeShop || id == null || !validDocumentId(id)) return;"
    ]
   ],
   [
    72,
    1,
    [
     "    if (!_activeShop) return;"
    ]
   ],
   [
    42,
    0,
    [
     "  // Keep removed fields alive until their widgets have unmounted.",
     "  final _ownedFields = <TextEditingController>{};",
     "  TextEditingController newAttributeField() {",
     "    final field = TextEditingController();",
     "    _ownedFields.add(field);",
     "    return field;",
     "  }",
     ""
    ]
   ],
   [
    24,
    0,
    [
     "  final String _shopId = ShopGlobal.instance.shopId;",
     "  bool get _activeShop => !isClosed && validDocumentId(_shopId) &&",
     "      _shopId == ShopGlobal.instance.shopId && _shopId == UserGlobal.instance.shopId;",
     ""
    ]
   ],
   [
    3,
    0,
    [
     "import 'package:shopfinder/app/data/services/user_global.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/add_product/add_product_screen.dart": [
  "9fcbf2ab5421639d52cc3341b5fdba48ad9b4fd8cc8dfb9f520c90cb21d7ca65",
  "2a73885e115a8b00816ab9bf4e48951f880ca11cefd905a2b8a0faeae46213a4",
  [
   [
    989,
    1,
    [
     "                    controller.categorySpecific[name] = controller.newAttributeField();"
    ]
   ],
   [
    977,
    0,
    [
     "                  if (!mounted) return;"
    ]
   ],
   [
    928,
    1,
    [
     "    final fieldName = controller.newAttributeField();"
    ]
   ],
   [
    19,
    0,
    [
     "",
     "  @override",
     "  State<AddProductScreen> createState() => _AddProductScreenState();",
     "}",
     "",
     "class _AddProductScreenState",
     "    extends FormControllerState<AddProductScreen, AddProductController> {",
     "  @override",
     "  AddProductController createController() => AddProductController();"
    ]
   ],
   [
    17,
    1,
    [
     "class AddProductScreen extends StatefulWidget {"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/create_shop/create_shop_controller.dart": [
  "2444e00cba017e4f3382f446802d5c1e73c09960ad94b7c0928b4b0208106595",
  "815df1ccb43868471ecf61a24d80c8c2c80d17986245a3ca048671391384c77f",
  [
   [
    514,
    0,
    [
     "      if (isClosed || ownerId != UserGlobal.instance.userId) return;"
    ]
   ],
   [
    508,
    0,
    [
     "      if (ownerId != UserGlobal.instance.userId) return;"
    ]
   ],
   [
    505,
    1,
    [
     "          .doc(ownerId)"
    ]
   ],
   [
    451,
    1,
    [
     "        ownerId: ownerId,"
    ]
   ],
   [
    448,
    0,
    [
     "      if (isClosed || ownerId != UserGlobal.instance.userId) return;"
    ]
   ],
   [
    434,
    0,
    [
     "      if (isClosed || ownerId != UserGlobal.instance.userId) return;"
    ]
   ],
   [
    405,
    0,
    [
     "    if (isClosed || isLoading.value) return;",
     "    final ownerId = UserGlobal.instance.userId;",
     "    if (!validDocumentId(ownerId)) {",
     "      Get.snackbar('Sign in required', 'Please sign in to create a shop.');",
     "      return;",
     "    }"
    ]
   ],
   [
    74,
    0,
    [
     "    shopNo.dispose();",
     "    street.dispose();",
     "    area.dispose();",
     "    city.dispose();",
     "    pincode.dispose();"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/create_shop/create_shop_screen.dart": [
  "4af6bf95ff429083034159be9f731aee8bfc0d52df18a88dc8407fef8ce6ba8b",
  "5daf10e587187e73f3a676ba9a62d69409821efc8ee218f5379c07aaaf0d3d2d",
  [
   [
    641,
    0,
    [
     "          if (controller.isClosed) return;"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_dashboard/shop_dashboard_controller.dart": [
  "a703037faa2bc18be5901cfc3f6f036f5c2cd3dd3c36c39c79129319b127c659",
  "343d370f771aba4a5566fc4575eaa3e70e7a7eb7143933a137abad966e2cdd89",
  [
   [
    943,
    5,
    [
     "    if (isClosed) return;",
     "    if (!await SessionSignOut.run()) {",
     "      Get.snackbar('Sign out failed', 'Please try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    724,
    1,
    [
     "          .doc(requireDocumentId(product.productId))"
    ]
   ],
   [
    635,
    1,
    [
     "      recentProducts[index] = ProductModel.fromMap({...data, 'productId': doc.id});"
    ]
   ],
   [
    625,
    1,
    [
     "      final doc = await FirebaseFirestore.instance.collection('products').doc(requireDocumentId(id)).get();"
    ]
   ],
   [
    604,
    1,
    [
     "        listedDocs.map((doc) => ProductModel.fromMap({...doc.data(), 'productId': doc.id})),"
    ]
   ],
   [
    383,
    0,
    [
     "    if (isClosed) return;"
    ]
   ],
   [
    28,
    1,
    [
     "        .snapshots().map((doc) {",
     "          final data = doc.data();",
     "          if (data == null || UserGlobal.instance.shopId != id) return null;",
     "          return <String, dynamic>{...data, 'shopId': doc.id};",
     "        }),"
    ]
   ],
   [
    16,
    1,
    []
   ],
   [
    12,
    1,
    [
     "import '../../../data/services/session_sign_out.dart';"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_dashboard/shop_dashboard_screen.dart": [
  "95c6c1ebff2ed8eb9a6e77bfaf1b36796c729145f822f352235f32de6779e4ff",
  "e9cb50b147bc64f9520364ea66e0c224605f7d4de02633e9ac6b3964fcb19ebd",
  [
   [
    21172,
    1,
    [
     "                  shopId: UserGlobal.instance.shopId ?? '',"
    ]
   ],
   [
    20591,
    1,
    [
     "                              .doc(shopId!)"
    ]
   ],
   [
    20585,
    0,
    [
     "                          final shopId = UserGlobal.instance.shopId;",
     "                          if (!validDocumentId(shopId) ||",
     "                              shopId != ShopGlobal.instance.shopId) {",
     "                            Get.snackbar('Shop unavailable', 'Reopen your dashboard.');",
     "                            return;",
     "                          }"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_follower_notifications/shop_follower_notification_controller.dart": [
  "b6c92b845b669c7ee1adeadb5f4f84a18ae65bfb7f90573e9b376a70f0dc3b51",
  "a074b03d212894938ebdada9ac7fba308ec0125fd495c23fa67506e3b39de133",
  [
   [
    100,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    97,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    88,
    0,
    [
     "      if (isClosed || sheetIsCurrent?.call() != true) return;"
    ]
   ],
   [
    61,
    1,
    [
     "    if (!validDocumentId(id) || id != UserGlobal.instance.shopId) {"
    ]
   ],
   [
    59,
    0,
    [
     "    if (isClosed || isSending.value) return;"
    ]
   ],
   [
    48,
    1,
    [
     "      if (!isClosed) isLoadingAllowance.value = false;"
    ]
   ],
   [
    47,
    0,
    [
     "    } catch (_) {",
     "      if (!isClosed) {",
     "        limit.value = 0;",
     "        Get.snackbar('Unavailable', 'Could not load notification allowance.');",
     "      }"
    ]
   ],
   [
    39,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    35,
    1,
    [
     "    if (isClosed) return;",
     "    if (!validDocumentId(id) || id != UserGlobal.instance.shopId) {",
     "      isLoadingAllowance.value = false;",
     "      return;",
     "    }"
    ]
   ],
   [
    17,
    1,
    [
     "  final String? shopId = UserGlobal.instance.shopId;",
     "  bool Function()? sheetIsCurrent;"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_follower_notifications/shop_follower_notification_sheet.dart": [
  "465d2aee735a3ed461302524eff24928cf2916e2e9e73ea74bae7ef1bc51188b",
  "4b70d13fe0643138c5448e47a474ae775b3167ff625ff55c4cdab7d0684a3a76",
  [
   [
    25,
    0,
    [
     "    final route = ModalRoute.of(context);",
     "    c.sheetIsCurrent = () => route?.isCurrent == true;"
    ]
   ],
   [
    20,
    2,
    [
     "  @override",
     "  State<ShopFollowerNotificationSheet> createState() => _ShopFollowerNotificationSheetState();",
     "}",
     "",
     "class _ShopFollowerNotificationSheetState",
     "    extends FormControllerState<ShopFollowerNotificationSheet, ShopFollowerNotificationController> {",
     "  @override",
     "  ShopFollowerNotificationController createController() => ShopFollowerNotificationController();",
     "",
     "  ShopFollowerNotificationController get c => controller;"
    ]
   ],
   [
    15,
    3,
    []
   ],
   [
    9,
    1,
    []
   ],
   [
    5,
    1,
    [
     "class ShopFollowerNotificationSheet extends StatefulWidget {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_gallery/shop_gallery_controller.dart": [
  "1223e4b2309ccd689be8ad1994a4aa809f5f3c0f2cd42f2898d9d70e0acde81a",
  "ffa0ea22e8ac1d86d2fd4c73ea915256df6c1bda341ebd55a6fba92be5c8db7a",
  [
   [
    175,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    157,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    152,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    122,
    0,
    [
     "    if (isClosed) return;",
     "    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    64,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    56,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    49,
    0,
    [
     "    if (isClosed || !validDocumentId(shopId)) return;"
    ]
   ],
   [
    40,
    1,
    [
     "  final String shopId = UserGlobal.instance.shopId ?? '';"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_gallery/shop_gallery_screen.dart": [
  "f73be7b1f65998e8d8710d75ef6e5390868746750b47f27a38aaedab257941f9",
  "1594b0111caaecca800eee5238c73608ff95ee70a6fed239013a2c9e0b71060f",
  [
   [
    19,
    0,
    [
     "    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_insight/shop_insight_controller.dart": [
  "e7686353dc894909cc4c39ae3bda13a10bc554c66a027170367824b78debab88",
  "46526e29d5177c25c1efaa10cce52507018b58d4413d787fc914b7622448687e",
  [
   [
    192,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    178,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    163,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    135,
    0,
    [
     "    if (isClosed) return;",
     "    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    64,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    40,
    1,
    []
   ],
   [
    38,
    1,
    [
     "    if (!validDocumentId(shopId)) {"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_insight/shop_insight_screen.dart": [
  "198ba0b1481b7ba66ecd4a1f616090eebec953913c5ccd9ab04ca6b43f35c206",
  "cc9e49cafcad9715df75589cee3ccdd59658f7d4e2026a8e6193a6aab4c11135",
  [
   [
    16,
    0,
    [
     "    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_location/shop_location_controller.dart": [
  "7ebb37d5cbc103d88b57893be8d6a3028e06d47ea397d4ed361d05e676016c01",
  "82009d982a61f15244982f81171528cd9c76d6e64f5da79e379966a4080ff28d",
  [
   [
    105,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    95,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    91,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    63,
    0,
    [
     "    if (isClosed) return;",
     "    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    51,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    39,
    1,
    [
     "        final address = doc.data()?['address'];",
     "        if (address is! Map) return;"
    ]
   ],
   [
    37,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    30,
    0,
    [
     "    if (isClosed || !validDocumentId(shopId)) return;"
    ]
   ],
   [
    21,
    1,
    [
     "  final String shopId = UserGlobal.instance.shopId ?? '';"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_location/shop_location_screen.dart": [
  "1d401a533ae7be8902b87a79d82e65c71d80c8aee10da08ac0a121786345192f",
  "04d337e5d7d33cbe92734c8b5d0be6faa0d0651d57eb60566d27d7e8eb68db19",
  [
   [
    201,
    0,
    [
     "          if (controller.isClosed) return;"
    ]
   ],
   [
    18,
    0,
    [
     "    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_timing/shop_timing_controller.dart": [
  "b456898d63ab07c9b122104327aa514811db0bf2318ce4d68d9d194a43466bbc",
  "22d553f0842193c6201bcab408a404ea69e9037a3d74ef56982f833d332048b8",
  [
   [
    89,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    80,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    76,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    74,
    0,
    [
     "    if (isClosed) return;",
     "    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');",
     "      return;",
     "    }"
    ]
   ],
   [
    61,
    0,
    [
     "      if (isClosed) return;"
    ]
   ],
   [
    48,
    0,
    [
     "      if (isClosed || UserGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    41,
    0,
    [
     "    if (isClosed || !validDocumentId(shopId)) return;"
    ]
   ],
   [
    12,
    2,
    [
     "  final String shopId = UserGlobal.instance.shopId ?? '';"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/shop_timing/shop_timing_screen.dart": [
  "6313b6cee82b0fc13991ca44d40c0235caf578fa2626f9b45f586573cf303012",
  "a0e2c9fd434bd01279dc8ff384b4d7d31f1d75d41e3d3accb378dc631d4df5f8",
  [
   [
    25,
    0,
    [
     "    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    0,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/view_shop_profile/edit_shop_profile_screen.dart": [
  "75354f6c5754f786f2c727ef0986005b4151b50bbdca8985743dce3d1a755c5a",
  "3ee3894e99d265f5a9b56a571efe15a6d39f326fd00e0795f6ef61cf70f518d7",
  [
   [
    254,
    1,
    [
     "    if (!mounted || confirmed != true || !validDocumentId(_shop.shopId)) return;"
    ]
   ],
   [
    217,
    1,
    [
     "    if (!mounted || ShopGlobal.instance.shopId != shopId) return;",
     "    ShopGlobal.instance.setShop(ShopModel.fromMap({...data, 'shopId': doc.id}));"
    ]
   ],
   [
    211,
    1,
    [
     "    if (!validDocumentId(shopId)) return;"
    ]
   ],
   [
    143,
    1,
    [
     "    if (!validDocumentId(shopId)) {"
    ]
   ],
   [
    2,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/shopkeeper/widgets/add_banner_bottom_sheet.dart": [
  "8d1845d9b051a0f49b68f896c433eab921f12ad400b66484d378cb7b7218ba1c",
  "59be46350d4e4ea37e6a20578149a337deb5bb590095a9bb34852ffe245b3dd3",
  [
   [
    363,
    2,
    [
     "                                        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {",
     "                                          setState(() => isUploading = false);",
     "                                          Navigator.pop(context);",
     "                                        }"
    ]
   ],
   [
    334,
    0,
    [
     "                                        if (ShopGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    324,
    1,
    [
     "                                          shopId,"
    ]
   ],
   [
    322,
    0,
    [
     "                                        if (ShopGlobal.instance.shopId != shopId) return;"
    ]
   ],
   [
    319,
    1,
    [
     "                                              url.trim();"
    ]
   ],
   [
    314,
    1,
    [
     "                                                shopId,"
    ]
   ],
   [
    300,
    1,
    [
     "                                                  url.trim(),"
    ]
   ],
   [
    298,
    1,
    [
     "                                        (url.isNotEmpty &&"
    ]
   ],
   [
    248,
    1,
    [
     "                                url.trim(),"
    ]
   ],
   [
    244,
    1,
    [
     "                          if (url.isNotEmpty)"
    ]
   ],
   [
    233,
    2,
    [
     "                            onChanged: (value) {",
     "                              url = value;",
     "                              if (url.isNotEmpty) {"
    ]
   ],
   [
    216,
    1,
    [
     "                            key: ValueKey(urlVersion),"
    ]
   ],
   [
    127,
    1,
    [
     "                                  url = '';",
     "                                  urlVersion++;"
    ]
   ],
   [
    125,
    1,
    [
     "                                if (context.mounted && croppedImage != null) {"
    ]
   ],
   [
    119,
    1,
    [
     "                              if (context.mounted && selectedImage != null) {"
    ]
   ],
   [
    22,
    1,
    [
     "    final shopId = ShopGlobal.instance.shopId;",
     "    if (!validDocumentId(shopId)) {",
     "      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');",
     "      return;",
     "    }",
     "    var url = '';",
     "    var urlVersion = 0;"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/routes/app_routes.dart": [
  "f98a41d7d456b3d8b413029dda11def301550ce43a878ee5e7f091526ea76540",
  "4deccbbde70a70c1d7d5fb384306d58bae41e9bf90e10684f5ff8bda13daca07",
  [
   [
    163,
    1,
    []
   ],
   [
    143,
    1,
    []
   ],
   [
    16,
    1,
    []
   ],
   [
    2,
    1,
    []
   ]
  ]
 ],
 "lib/main.dart": [
  "3c2a3363ca50b8ce874e866beb1159eedc8916b6a8b816e2212185d5a4e650ff",
  "92416bb32e3251e7d9f21b328929120353dc8e9b52d73cbdc02e082ab30c107b",
  [
   [
    27,
    0,
    [
     "  AppBootstrap.installErrorHandlers();"
    ]
   ],
   [
    0,
    0,
    [
     "import 'app/bootstrap/app_bootstrap.dart';"
    ]
   ]
  ]
 ],
 "lib/app/data/services/session_sign_out.dart": [
  null,
  "48009148619c420a2ab63284ca16a316d44e865206c0ab04c137d97c62f480ed",
  [
   [
    0,
    0,
    [
     "import 'package:firebase_auth/firebase_auth.dart';",
     "import 'package:flutter/foundation.dart';",
     "",
     "import 'firebase_auth_service.dart';",
     "import 'hive_service.dart';",
     "import 'shop_global.dart';",
     "import 'user_global.dart';",
     "",
     "/// Concurrent taps must share a single sign-out and cache cleanup.",
     "class SessionSignOut {",
     "  static Future<bool>? _pending;",
     "",
     "  static Future<bool> run() =>",
     "      _pending ??= _clear().whenComplete(() { _pending = null; });",
     "",
     "  static Future<bool> _clear() async {",
     "    try {",
     "      await FirebaseAuthService().logout();",
     "    } catch (_) {",
     "      return false;",
     "    }",
     "    if (FirebaseAuth.instance.currentUser != null) return false;",
     "    UserGlobal.instance.clear();",
     "    ShopGlobal.instance.clear();",
     "    try {",
     "      await Future.wait([HiveService.clearCustomer(), HiveService.clearShopkeeper()]);",
     "    } catch (error, stack) {",
     "      FlutterError.reportError(FlutterErrorDetails(",
     "        exception: error,",
     "        stack: stack,",
     "        library: 'session cache cleanup',",
     "      ));",
     "    }",
     "    return FirebaseAuth.instance.currentUser == null;",
     "  }",
     "}",
     ""
    ]
   ]
  ]
 ],
 "lib/app/utils/document_id.dart": [
  null,
  "782155b3cfabfa29c159702f2f14af67a5b95d3cf58aa1a345e9e3929634419f",
  [
   [
    0,
    0,
    [
     "import 'dart:convert';",
     "",
     "/// Validate a single Firestore document ID, never a path. Do not rewrite",
     "/// identifiers on writes, since a different ID could target another record.",
     "bool validDocumentId(String? id) =>",
     "    id != null &&",
     "    id.trim().isNotEmpty &&",
     "    id != '.' &&",
     "    id != '..' &&",
     "    !id.contains('/') &&",
     "    !(id.startsWith('__') && id.endsWith('__')) &&",
     "    utf8.encode(id).length <= 1500;",
     "",
     "String requireDocumentId(String? id) {",
     "  if (!validDocumentId(id)) {",
     "    throw ArgumentError('A valid document ID is required.');",
     "  }",
     "  return id!;",
     "}",
     ""
    ]
   ]
  ]
 ],
 "lib/app/widgets/form_controller_state.dart": [
  null,
  "5adf59f2a33c9cb1588bb68c41697353ae283a5ab805e8f2e0aebeabec89b166",
  [
   [
    0,
    0,
    [
     "import 'package:flutter/widgets.dart';",
     "import 'package:get/get.dart';",
     "",
     "/// Each mounted form owns its own GetX lifecycle, including during overlapping",
     "/// navigation animations. These controllers are never registered globally.",
     "abstract class FormControllerState<W extends StatefulWidget,",
     "    C extends GetxController> extends State<W> {",
     "  C createController();",
     "  late final C controller;",
     "",
     "  @override",
     "  void initState() {",
     "    super.initState();",
     "    controller = createController();",
     "    controller.onStart();",
     "  }",
     "",
     "  @override",
     "  void dispose() {",
     "    controller.onDelete();",
     "    super.dispose();",
     "  }",
     "}",
     ""
    ]
   ]
  ]
 ],
 "lib/app/widgets/shop_unavailable.dart": [
  null,
  "236595c4b6bff4f985b1dadfd37dd6ff8f0126030cdbb39e40bdd1b4cc6334e6",
  [
   [
    0,
    0,
    [
     "import 'package:flutter/material.dart';",
     "",
     "class ShopUnavailable extends StatelessWidget {",
     "  const ShopUnavailable({super.key});",
     "",
     "  @override",
     "  Widget build(BuildContext context) {",
     "    return Scaffold(",
     "      appBar: AppBar(title: const Text('Shop unavailable')),",
     "      body: const Center(",
     "        child: Padding(",
     "          padding: EdgeInsets.all(24),",
     "          child: Text(",
     "            'Your shop details are unavailable. Return to the dashboard '",
     "            'and reopen your shop.',",
     "            textAlign: TextAlign.center,",
     "          ),",
     "        ),",
     "      ),",
     "    );",
     "  }",
     "}",
     ""
    ]
   ]
  ]
 ],
 "test/stability_test.dart": [
  null,
  "5c32663a414dcfabfa2231173bb5c0b19e6928f53c2007553ed7de61eb95eaf7",
  [
   [
    0,
    0,
    [
     "import 'package:flutter/material.dart';",
     "import 'package:flutter_test/flutter_test.dart';",
     "import 'package:get/get.dart';",
     "import 'package:shopfinder/app/data/models/user_model.dart';",
     "import 'package:shopfinder/app/modules/shop_recharge/recharge_page.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';",
     "import 'package:shopfinder/app/widgets/form_controller_state.dart';",
     "",
     "class _Fields extends GetxController {",
     "  final email = TextEditingController();",
     "  int closes = 0;",
     "",
     "  @override",
     "  void onClose() {",
     "    closes++;",
     "    email.dispose();",
     "    super.onClose();",
     "  }",
     "}",
     "",
     "class _Form extends StatefulWidget {",
     "  const _Form({super.key});",
     "",
     "  @override",
     "  State<_Form> createState() => _FormState();",
     "}",
     "",
     "class _FormState extends FormControllerState<_Form, _Fields> {",
     "  @override",
     "  _Fields createController() => _Fields();",
     "",
     "  @override",
     "  Widget build(BuildContext context) => TextField(controller: controller.email);",
     "}",
     "",
     "void main() {",
     "  test('rejects invalid IDs before building document references', () {",
     "    for (final id in <String?>[null, '', '  ', '.', '..', '/a', 'a/b', '__x__',",
     "      List.filled(501, '₹').join()]) {",
     "      expect(validDocumentId(id), isFalse);",
     "      expect(() => requireDocumentId(id), throwsArgumentError);",
     "    }",
     "    for (final id in ['SHOP_123', 'दुकान', List.filled(500, '₹').join()]) {",
     "      expect(requireDocumentId(id), id);",
     "    }",
     "  });",
     "",
     "  test('missing or malformed shop links cannot create a document path', () {",
     "    for (final value in <Object?>[null, '', '  ', 'a/b', 123]) {",
     "      expect(UserModel.fromMap({'userId': 'u', 'shopId': value}).shopId, isNull);",
     "    }",
     "    expect(UserModel.fromMap({'userId': 'u', 'shopId': 's'}).shopId, 's');",
     "  });",
     "",
     "  testWidgets('invalid package routes can render without Firebase', (tester) async {",
     "    for (final id in ['', '  ', 'bad/path']) {",
     "      await tester.pumpWidget(MaterialApp(",
     "        home: PackageSelectionPage(key: ValueKey(id), shopId: id),",
     "      ));",
     "      expect(find.text('Shop unavailable'), findsOneWidget);",
     "      expect(tester.takeException(), isNull);",
     "    }",
     "  });",
     "",
     "  testWidgets('overlapping forms close independently and reopen cleanly', (tester) async {",
     "    final first = GlobalKey<_FormState>();",
     "    final second = GlobalKey<_FormState>();",
     "    Widget forms(bool showFirst) => MaterialApp(",
     "      home: Scaffold(body: Column(children: [",
     "        if (showFirst) _Form(key: first),",
     "        _Form(key: second),",
     "      ])),",
     "    );",
     "    await tester.pumpWidget(forms(true));",
     "    final old = first.currentState!.controller;",
     "    final live = second.currentState!.controller;",
     "    expect(identical(old, live), isFalse);",
     "    old.email.text = 'old';",
     "    await tester.pumpWidget(forms(false));",
     "    expect(old.closes, 1);",
     "    expect(live.closes, 0);",
     "    await tester.enterText(find.byType(TextField), 'live');",
     "    await tester.pumpWidget(forms(true));",
     "    expect(first.currentState!.controller.email.text, isEmpty);",
     "    expect(second.currentState!.controller.email.text, 'live');",
     "    await tester.pumpWidget(const SizedBox.shrink());",
     "    expect(live.closes, 1);",
     "    expect(old.closes, 1);",
     "    expect(tester.takeException(), isNull);",
     "  });",
     "}",
     ""
    ]
   ]
  ]
 ]
};
const web=true;
const webUpdates={
 "lib/app/modules/shop_recharge/recharge_page.dart": [
  "891470922560ca139ba68f8e232347a71d2eca1c8660381b1e9ab590e3e16961",
  "1023a41835921b7904b8f639da0c6082a6dbda0396d9f7be071737cfe221926a",
  [
   [
    516,
    1,
    [
     "                            ...limits"
    ]
   ],
   [
    493,
    1,
    [
     "                      if (limits.isNotEmpty)"
    ]
   ],
   [
    475,
    1,
    [
     "                              _count(packageSnapshot.data?.data()?['videoLimit']);"
    ]
   ],
   [
    473,
    1,
    [
     "                          final storedLimit = _count(data['videoLimit']);"
    ]
   ],
   [
    466,
    1,
    [
     "                      if (validDocumentId(activePackageId))"
    ]
   ],
   [
    458,
    1,
    [
     "                            '${limits.length}',"
    ]
   ],
   [
    437,
    1,
    [
     "                            data['packageStartDate'] is Timestamp"
    ]
   ],
   [
    358,
    1,
    [
     "                          if (data['packageExpiryDate'] is Timestamp && isActive)"
    ]
   ],
   [
    266,
    1,
    [
     "              final rawId = data['activePackageId'];",
     "              final activePackageId = rawId is String ? rawId.trim() : '';",
     "              final rawLimits = data['categoryLimits'];",
     "              final limits = rawLimits is Map<String, dynamic>",
     "                  ? rawLimits",
     "                  : const <String, dynamic>{};"
    ]
   ],
   [
    257,
    0,
    [
     "              if (snapshot.hasError) {",
     "                return _buildEmptyCard(",
     "                  icon: Icons.cloud_off,",
     "                  text: 'Unable to load subscription',",
     "                  subtitle: 'Check your connection and reopen this page.',",
     "                );",
     "              }",
     ""
    ]
   ],
   [
    60,
    0,
    [
     "    if (!validDocumentId(shopId)) return const ShopUnavailable();"
    ]
   ],
   [
    14,
    0,
    [
     "",
     "  static int _count(Object? value) {",
     "    if (value is num && value.isFinite) return value.toInt();",
     "    return int.tryParse(value?.toString() ?? '') ?? 0;",
     "  }"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/widgets/shop_unavailable.dart';",
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ],
 "lib/app/modules/customer/redeem_request_screen/redeem_request_controller.dart": [
  "a71ae2859c5c0c9a0d092bc86fd17cc146ddb20b949f2de998cae45c49dc7dae",
  "39d5c8fda7d962b2af4273d2f254ba0ea0da38a2f5db43b2d5442da480885842",
  [
   [
    130,
    1,
    [
     "      if (!_active) return;",
     "      // A refresh failure must not make a completed withdrawal look failed.",
     "      try {",
     "        await _fetchMonthlyRedeemCount();",
     "      } catch (_) {",
     "        if (_active) monthlyRedeemCount.value++;",
     "      }",
     "      if (!_active) return;"
    ]
   ],
   [
    124,
    0,
    [
     "      if (!_active) return;"
    ]
   ],
   [
    72,
    1,
    [
     "    if (!_active || isLoading.value || !canRequestRedeem) return;"
    ]
   ],
   [
    65,
    1,
    [
     "    if (_active) monthlyRedeemCount.value = snapshot.docs.length;"
    ]
   ],
   [
    51,
    0,
    [
     "    }, onError: (Object error) {",
     "      if (_active) walletBalance.value = 0;"
    ]
   ],
   [
    43,
    2,
    [
     "      if (_active && snapshot.exists) {"
    ]
   ],
   [
    35,
    1,
    []
   ],
   [
    32,
    1,
    [
     "    _fetchMonthlyRedeemCount().catchError((Object error) {",
     "      if (_active) AppHelpers.showError(message: 'Unable to load request history.');",
     "    });"
    ]
   ],
   [
    31,
    0,
    [
     "    if (!_active) return;"
    ]
   ],
   [
    10,
    1,
    [
     "  final String currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';",
     "  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _balanceWatch;",
     "  bool get _active => !isClosed && validDocumentId(currentUserUid) &&",
     "      currentUserUid == FirebaseAuth.instance.currentUser?.uid;"
    ]
   ],
   [
    1,
    0,
    [
     "import 'package:shopfinder/app/utils/document_id.dart';"
    ]
   ]
  ]
 ]
};
function check(file){
  let current=process.cwd();
  for(const part of file.split('/')){
    if(!part||part==='.'||part==='..')throw Error('Unsafe path '+file);
    current=path.join(current,part);
    if(fs.lstatSync(current,{throwIfNoEntry:false})?.isSymbolicLink())throw Error('Symlink in '+file);
  }
}
function main(){
  const args=process.argv.slice(2);
  if(args.some(arg=>arg!=='--dry-run'))throw Error('Only --dry-run is supported.');
  if(!fs.existsSync('pubspec.yaml')||!/^name:\s*shopfinder\s*$/m.test(fs.readFileSync('pubspec.yaml','utf8')))
    throw Error('Run beside the ShopFinder pubspec.yaml.');
  if(web!==fs.existsSync('lib/app/data/services/web_upload_check.dart') || (web&&!fs.existsSync('web/index.html')))
    throw Error('Wrong project. This script is for '+(web?'the Flutter web project.':'the previously patched Android project.'));
  const plan=[], conflicts=[];
  for(const [file,original] of Object.entries(changes)){
    check(file);
    const old=fs.existsSync(file)?fs.readFileSync(file):null;
    const raw=old?.toString('utf8')??'';
    const bom=raw.startsWith('\uFEFF')?'\uFEFF':'';
    const text=raw.slice(bom.length).replace(/\r\n/g,'\n');
    const digest=old===null?null:hash(text);
    const updated=webUpdates[file];
    const [before,after,edits]=updated && (digest===updated[0] || digest===updated[1]) ? updated : original;
    if(file.endsWith('/recharge_page.dart') && text.includes('liveHistory(') && !fs.existsSync('lib/app/widgets/live_history.dart'))
      console.warn('The existing recharge page requires lib/app/widgets/live_history.dart. Restore this dependency before building.');
    if(digest===after)continue;
    if(digest!==before){conflicts.push(file);continue;}
    const lines=old===null?[]:text.split('\n');
    for(const [offset,count,added] of edits)lines.splice(offset,count,...added);
    const result=lines.join('\n');
    if(hash(result)!==after)throw Error('Failed verification for '+file);
    const data=bom+(raw.includes('\r\n')?result.replace(/\n/g,'\r\n'):result);
    plan.push({file,old,data});
  }
  if(conflicts.length)throw Error('No changes made. Local versions differ in\n'+conflicts.join('\n'));
  if(!plan.length)return console.log('Already up to date.');
  for(const item of plan)console.log(item.old?'Update':'Create',item.file);
  if(args.length)return console.log('Dry run complete. No files written.');
  const backup=fs.mkdtempSync(path.resolve('.shopfinders-backup-'));
  console.log('Backup directory',backup);
  for(const {file,old} of plan){
    if(old===null)continue;
    const dest=path.join(backup,file+'.bak');
    fs.mkdirSync(path.dirname(dest),{recursive:true});
    fs.writeFileSync(dest,old,{flag:'wx'});
  }
  fs.writeFileSync(path.join(backup,'manifest.json'),JSON.stringify(plan.map(({file,old})=>({file,created:old===null})),null,2));
  const done=[];
  try{
    for(const item of plan){
      const {file,old,data}=item;
      check(file);
      fs.mkdirSync(path.dirname(file),{recursive:true});
      if(old===null)fs.writeFileSync(file,data,{flag:'wx'});
      else{
        if(!old.equals(fs.readFileSync(file)))throw Error('Changed during patch '+file);
        const tmp=path.join(backup,'next.tmp');
        fs.writeFileSync(tmp,data,{flag:'wx',mode:fs.statSync(file).mode});
        fs.renameSync(tmp,file);
      }
      done.push(item);
      if(fs.readFileSync(file,'utf8')!==data)throw Error('Write failed '+file);
    }
  }catch(error){
    for(const {file,old,data} of done.reverse()){
      try{
        if(fs.readFileSync(file,'utf8')!==data)throw Error('File changed');
        if(old===null)fs.unlinkSync(file);
        else fs.writeFileSync(file,old);
      }catch{console.error('Check backup for',file);}
    }
    throw error;
  }
  console.log('Applied and verified',plan.length,'files.');
}
try{main();}catch(error){console.error(error.message);process.exitCode=1;}
