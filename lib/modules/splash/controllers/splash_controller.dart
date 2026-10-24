import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../../auth/services/auth_service.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _resolveInitialRoute();
  }

  Future<void> _resolveInitialRoute() async {
    final auth = Get.find<AuthService>();
    if (auth.signedIn) {
      Get.offAllNamed(Routes.HOME);
    } else {
      Get.offAllNamed(Routes.LOGIN);
    }
  }
}
