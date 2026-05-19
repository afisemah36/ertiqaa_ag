import 'package:get/get.dart';
import '../controllers/dashboard_controller.dart';
import '../../data/datasources/dashboard_remote_datasource.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/usecases/get_dashboard_stats.dart';
import '../../../progress/domain/repositories/progress_repository.dart';
import '../../../notifications/domain/repositories/notification_repository.dart';

/// Dashboard Binding
class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DashboardRemoteDataSource>(
      () => DashboardRemoteDataSourceImpl(),
    );

    Get.lazyPut(
      () => DashboardRepositoryImpl(
        remoteDataSource: Get.find<DashboardRemoteDataSource>(),
      ),
    );

    Get.lazyPut(
      () => GetDashboardStatsUseCase(Get.find<DashboardRepositoryImpl>()),
    );

    Get.lazyPut(
      () => DashboardController(
        getDashboardStatsUseCase: Get.find(),
        progressRepository: Get.isRegistered<ProgressRepository>() 
            ? Get.find<ProgressRepository>() 
            : null,
        notificationsRepository: Get.isRegistered<NotificationRepository>() 
            ? Get.find<NotificationRepository>() 
            : null,
      ),
    );
  }
}
