import 'package:get/get.dart';
import '../controllers/formations_controller.dart';
import '../../data/datasources/formation_remote_datasource.dart';
import '../../data/repositories/formation_repository_impl.dart';
import '../../domain/usecases/formation_usecases.dart';

/// Formations Binding
class FormationsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FormationRemoteDataSource>(
      () => FormationRemoteDataSourceImpl(),
      fenix: true,
    );

    Get.lazyPut(
      () => FormationRepositoryImpl(
        remoteDataSource: Get.find<FormationRemoteDataSource>(),
      ),
      fenix: true,
    );

    Get.lazyPut(() => GetFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetFormationDetailsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => SearchFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => EnrollFormationUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetEnrolledFormationsUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);
    Get.lazyPut(() => GetCategoriesUseCase(Get.find<FormationRepositoryImpl>()), fenix: true);

    Get.lazyPut(
      () => FormationsController(
        getFormationsUseCase: Get.find(),
        getFormationDetailsUseCase: Get.find(),
        searchFormationsUseCase: Get.find(),
        enrollFormationUseCase: Get.find(),
        getEnrolledFormationsUseCase: Get.find(),
        getCategoriesUseCase: Get.find(),
      ),
      fenix: true,
    );
  }
}

