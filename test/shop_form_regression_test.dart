import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/data/models/product_model.dart';
import 'package:shopfinder/app/modules/shopkeeper/add_product/add_product_controller.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setupFirebaseCoreMocks();
 setUpAll(() async {await Firebase.initializeApp();});
 testWidgets('Open add then edit and reopen add', (tester)async{
  tester.view.physicalSize=const Size(1280,1000);
  tester.view.devicePixelRatio=1;
  await tester.pumpWidget(GetMaterialApp(home:const Scaffold(),getPages:AppRoutes.routes));
  await tester.pumpAndSettle();
  final p=ProductModel(productId:'test',productName:'plate',videoUrl:'https://example.org/v.mp4');
  for(final edit in [false,true,false]){
    Get.toNamed(AppRoutes.addProduct,arguments:edit?p:<String,String>{});
    await tester.pumpAndSettle();
    expect(find.text(edit?'Update Product':'Add Product'),findsWidgets);
    final c=Get.find<AddProductController>();
    expect(c.productName.text,edit?'plate':'');
    expect(c.currentVideoUrl.value,edit?p.videoUrl:'');
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.isRegistered<AddProductController>(),false);
  }
  for(final item in [p,ProductModel(productId:'without')]){
    Get.to(()=>ProductDetailsScreen(product:item));
    await tester.pumpAndSettle();
    expect(find.text('Preview'),item.hasVideo?findsOneWidget:findsNothing);
    Get.back();await tester.pumpAndSettle();
  }
 });
}
