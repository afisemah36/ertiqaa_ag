import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../controllers/settings_controller.dart';
import '../../data/datasources/settings_local_datasource.dart';
import '../../data/repositories/settings_repository_impl.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SettingsLocalDataSource>(
      () => SettingsLocalDataSourceImpl(GetStorage()),
    );
    Get.lazyPut(
      () => SettingsRepositoryImpl(localDataSource: Get.find()),
    );
    Get.lazyPut(
      () => SettingsController(repository: Get.find()),
    );
  }
}
