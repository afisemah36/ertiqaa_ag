import 'package:get/get.dart';
import '../controllers/certificates_controller.dart';
import '../../data/datasources/certificate_remote_datasource.dart';
import '../../data/repositories/certificate_repository_impl.dart';

class CertificatesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CertificateRemoteDataSource>(() => CertificateRemoteDataSourceImpl(), fenix: true);
    Get.lazyPut(() => CertificateRepositoryImpl(remoteDataSource: Get.find()), fenix: true);
    Get.lazyPut(() => CertificatesController(repository: Get.find()), fenix: true);
  }
}
