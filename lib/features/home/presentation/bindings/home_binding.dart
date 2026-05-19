import 'package:get/get.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../dashboard/data/datasources/dashboard_remote_datasource.dart';
import '../../../dashboard/data/repositories/dashboard_repository_impl.dart';
import '../../../dashboard/domain/usecases/get_dashboard_stats.dart';
import '../../../formations/presentation/controllers/formations_controller.dart';
import '../../../formations/data/datasources/formation_remote_datasource.dart';
import '../../../formations/data/repositories/formation_repository_impl.dart';
import '../../../formations/domain/usecases/formation_usecases.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
import '../../../profile/data/datasources/profile_remote_datasource.dart';
import '../../../profile/data/repositories/profile_repository_impl.dart';
import '../../../profile/domain/usecases/profile_usecases.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/data/datasources/auth_local_datasource.dart';
import '../../../auth/data/repositories/auth_repository_impl.dart';
import '../../../auth/domain/usecases/login.dart';
import '../../../auth/domain/usecases/register.dart';
import '../../../auth/domain/usecases/logout.dart';
import '../../../auth/domain/usecases/get_current_user.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';
import '../../../settings/data/datasources/settings_local_datasource.dart';
import '../../../settings/data/repositories/settings_repository_impl.dart';
// Notifications
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../../../notifications/data/datasources/notification_remote_datasource.dart';
import '../../../notifications/data/repositories/notification_repository_impl.dart';
// Certificates
import '../../../certificates/presentation/controllers/certificates_controller.dart';
import '../../../certificates/data/datasources/certificate_remote_datasource.dart';
import '../../../certificates/data/repositories/certificate_repository_impl.dart';
// Progress
import '../../../progress/presentation/controllers/progress_controller.dart';
import '../../../progress/data/datasources/progress_remote_datasource.dart';
import '../../../progress/data/repositories/progress_repository_impl.dart';
import 'package:get_storage/get_storage.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // Auth dependencies
    Get.lazyPut<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl());
    Get.lazyPut<AuthLocalDataSource>(() => AuthLocalDataSourceImpl(GetStorage()));
    Get.lazyPut(() => AuthRepositoryImpl(remoteDataSource: Get.find<AuthRemoteDataSource>(), localDataSource: Get.find<AuthLocalDataSource>()));
    Get.lazyPut(() => LoginUseCase(Get.find<AuthRepositoryImpl>()));
    Get.lazyPut(() => RegisterUseCase(Get.find<AuthRepositoryImpl>()));
    Get.lazyPut(() => LogoutUseCase(Get.find<AuthRepositoryImpl>()));
    Get.lazyPut(() => GetCurrentUserUseCase(Get.find<AuthRepositoryImpl>()));
    Get.lazyPut(() => AuthController(
      loginUseCase: Get.find(), registerUseCase: Get.find(), logoutUseCase: Get.find(),
      getCurrentUserUseCase: Get.find(),
      localDataSource: Get.find<AuthLocalDataSource>(),
      authRepository: Get.find<AuthRepositoryImpl>(),
    ));

    // Dashboard dependencies
    Get.lazyPut<DashboardRemoteDataSource>(() => DashboardRemoteDataSourceImpl());
    Get.lazyPut(() => DashboardRepositoryImpl(remoteDataSource: Get.find<DashboardRemoteDataSource>()));
    Get.lazyPut(() => GetDashboardStatsUseCase(Get.find<DashboardRepositoryImpl>()));
    Get.lazyPut(() => DashboardController(getDashboardStatsUseCase: Get.find()));

    // Formations dependencies
    Get.lazyPut<FormationRemoteDataSource>(() => FormationRemoteDataSourceImpl(), fenix: true);
    Get.lazyPut(() => FormationRepositoryImpl(remoteDataSource: Get.find<FormationRemoteDataSource>()), fenix: true);
    Get.lazyPut(() => GetFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetFormationDetailsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => SearchFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => EnrollFormationUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetEnrolledFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetCategoriesUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => FormationsController(
      getFormationsUseCase: Get.find(), getFormationDetailsUseCase: Get.find(),
      searchFormationsUseCase: Get.find(), enrollFormationUseCase: Get.find(),
      getEnrolledFormationsUseCase: Get.find(), getCategoriesUseCase: Get.find(),
    ), fenix: true);

    // Profile dependencies
    Get.lazyPut<ProfileRemoteDataSource>(() => ProfileRemoteDataSourceImpl());
    Get.lazyPut(() => ProfileRepositoryImpl(remoteDataSource: Get.find()));
    Get.lazyPut(() => GetProfileUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => UpdateProfileUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => UploadAvatarUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => ProfileController(getProfileUseCase: Get.find(), updateProfileUseCase: Get.find(), uploadAvatarUseCase: Get.find()));

    // Settings dependencies
    Get.lazyPut<SettingsLocalDataSource>(() => SettingsLocalDataSourceImpl(GetStorage()));
    Get.lazyPut(() => SettingsRepositoryImpl(localDataSource: Get.find<SettingsLocalDataSource>()));
    Get.lazyPut(() => SettingsController(repository: Get.find<SettingsRepositoryImpl>()));

    // Notifications dependencies
    Get.lazyPut<NotificationRemoteDataSource>(() => NotificationRemoteDataSourceImpl(), fenix: true);
    Get.lazyPut(() => NotificationRepositoryImpl(remoteDataSource: Get.find<NotificationRemoteDataSource>()), fenix: true);
    Get.lazyPut(() => NotificationsController(repository: Get.find<NotificationRepositoryImpl>()), fenix: true);

    // Certificates dependencies
    Get.lazyPut<CertificateRemoteDataSource>(() => CertificateRemoteDataSourceImpl(), fenix: true);
    Get.lazyPut(() => CertificateRepositoryImpl(remoteDataSource: Get.find<CertificateRemoteDataSource>()), fenix: true);
    Get.lazyPut(() => CertificatesController(repository: Get.find<CertificateRepositoryImpl>()), fenix: true);

    // Progress dependencies
    Get.lazyPut<ProgressRemoteDataSource>(() => ProgressRemoteDataSourceImpl(), fenix: true);
    Get.lazyPut(() => ProgressRepositoryImpl(remoteDataSource: Get.find<ProgressRemoteDataSource>()), fenix: true);
    Get.lazyPut(() => ProgressController(repository: Get.find<ProgressRepositoryImpl>()), fenix: true);

    // Home controller
    Get.lazyPut(() => HomeController());
  }
}

