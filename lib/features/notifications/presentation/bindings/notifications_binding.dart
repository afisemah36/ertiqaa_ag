import 'package:get/get.dart';
import '../controllers/notifications_controller.dart';
import '../../data/datasources/notification_remote_datasource.dart';
import '../../data/repositories/notification_repository_impl.dart';

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotificationRemoteDataSource>(() => NotificationRemoteDataSourceImpl());
    Get.lazyPut(() => NotificationRepositoryImpl(remoteDataSource: Get.find()));
    Get.lazyPut(() => NotificationsController(repository: Get.find()));
  }
}
