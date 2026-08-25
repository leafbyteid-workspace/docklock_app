
import 'package:get/get.dart';

import '../../../../../data/local/isar/services/auth/pengguna/auth_service.dart';
import '../../../../../data/services/connection/alert_confirmation.dart';
import '../../../../../data/services/connection/internet_service.dart';
import '../../../../../routes/app_pages.dart';

class LayarPembukaController extends GetxController {
  late final AuthServicePengguna _auth;

  bool _initialized = false;

  @override
  void onReady() {
    super.onReady();

    if (_initialized) {
      return;
    }

    _initialized = true;

    _inisialisasi();
  }

  Future<void> _inisialisasi() async {
    try {
      _auth = Get.find<AuthServicePengguna>();

      final connected = await InternetService.hasConnection();

      if (!connected) {
        await _handleNoConnection();
        return;
      }

      final valid = await _auth.validasiSesi();

      if (valid) {
        await Get.offAllNamed(Routes.mainNavigasiPengguna);
      } else {
        await Get.offAllNamed(Routes.indexMasukPengguna);
      }
    } catch (e) {
      // Exeption handling can be added here if needed
    }
  }

  Future<void> _handleNoConnection() async {
    final context = Get.context;

    if (context == null) {
      return;
    }

    await AppConnectionDialog.noConnection(context);
  }
}
