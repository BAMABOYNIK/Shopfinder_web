import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Each mounted form owns its own GetX lifecycle, including during overlapping
/// navigation animations. These controllers are never registered globally.
abstract class FormControllerState<W extends StatefulWidget,
    C extends GetxController> extends State<W> {
  C createController();
  late final C controller;

  @override
  void initState() {
    super.initState();
    controller = createController();
    controller.onStart();
  }

  @override
  void dispose() {
    controller.onDelete();
    super.dispose();
  }
}
