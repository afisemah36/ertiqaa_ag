import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../controllers/profile_controller.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/profile_usecases.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/data/datasources/auth_local_datasource.dart';
import '../../../auth/data/repositories/auth_repository_impl.dart';
import '../../../auth/domain/usecases/login.dart';
import '../../../auth/domain/usecases/register.dart';
import '../../../auth/domain/usecases/logout.dart';
import '../../../auth/domain/usecases/get_current_user.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    // Auth dependencies (needed for logout button)
    if (!Get.isRegistered<AuthController>()) {
      Get.lazyPut<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(), fenix: true);
      Get.lazyPut<AuthLocalDataSource>(() => AuthLocalDataSourceImpl(GetStorage()), fenix: true);
      Get.lazyPut(() => AuthRepositoryImpl(remoteDataSource: Get.find<AuthRemoteDataSource>(), localDataSource: Get.find<AuthLocalDataSource>()), fenix: true);
      Get.lazyPut(() => LoginUseCase(Get.find<AuthRepositoryImpl>()), fenix: true);
      Get.lazyPut(() => RegisterUseCase(Get.find<AuthRepositoryImpl>()), fenix: true);
      Get.lazyPut(() => LogoutUseCase(Get.find<AuthRepositoryImpl>()), fenix: true);
      Get.lazyPut(() => GetCurrentUserUseCase(Get.find<AuthRepositoryImpl>()), fenix: true);
      Get.lazyPut(() => AuthController(
        loginUseCase: Get.find(),
        registerUseCase: Get.find(),
        logoutUseCase: Get.find(),
        getCurrentUserUseCase: Get.find(),
        localDataSource: Get.find<AuthLocalDataSource>(),
        authRepository: Get.find<AuthRepositoryImpl>(),
      ), fenix: true);
    }

    // Profile dependencies
    Get.lazyPut<ProfileRemoteDataSource>(() => ProfileRemoteDataSourceImpl());
    Get.lazyPut(() => ProfileRepositoryImpl(remoteDataSource: Get.find()));
    Get.lazyPut(() => GetProfileUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => UpdateProfileUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => UploadAvatarUseCase(Get.find<ProfileRepositoryImpl>()));
    Get.lazyPut(() => ProfileController(
      getProfileUseCase: Get.find(),
      updateProfileUseCase: Get.find(),
      uploadAvatarUseCase: Get.find(),
    ));
  }
}
