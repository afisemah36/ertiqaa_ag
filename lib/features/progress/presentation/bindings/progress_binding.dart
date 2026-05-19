import 'package:get/get.dart';
import '../controllers/progress_controller.dart';
import '../../data/datasources/progress_remote_datasource.dart';
import '../../data/repositories/progress_repository_impl.dart';
import '../../domain/repositories/progress_repository.dart';

class ProgressBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProgressRemoteDataSource>(() => ProgressRemoteDataSourceImpl());
    Get.lazyPut<ProgressRepository>(() => ProgressRepositoryImpl(remoteDataSource: Get.find<ProgressRemoteDataSource>()));
    Get.lazyPut(() => ProgressController(repository: Get.find<ProgressRepository>()), fenix: true);
  }
}

