import 'package:get/get.dart';

import 'report_feedback_controller.dart';

class ReportFeedbackBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ReportFeedbackController>(() => ReportFeedbackController());
  }
}
