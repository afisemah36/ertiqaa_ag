import 'package:get/get.dart';
import '../controllers/support_controller.dart';
import '../../data/datasources/support_remote_datasource.dart';
import '../../data/repositories/support_repository_impl.dart';

class SupportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SupportRemoteDataSource>(() => SupportRemoteDataSourceImpl());
    Get.lazyPut(() => SupportRepositoryImpl(remoteDataSource: Get.find()));
    Get.lazyPut(() => SupportController(repository: Get.find()));
  }
}
