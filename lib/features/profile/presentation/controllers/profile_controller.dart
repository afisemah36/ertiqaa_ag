import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/profile.dart';
import '../../domain/usecases/profile_usecases.dart';

class ProfileController extends GetxController {
  final GetProfileUseCase getProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final UploadAvatarUseCase uploadAvatarUseCase;

  ProfileController({
    required this.getProfileUseCase,
    required this.updateProfileUseCase,
    required this.uploadAvatarUseCase,
  });

  final Rx<Profile?> profile = Rx<Profile?>(null);
  final RxBool isLoading = false.obs;
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    isLoading.value = true;
    final result = await getProfileUseCase(const NoParams());
    result.fold(
      (failure) => Get.snackbar('خطأ', failure.message),
      (data) {
        profile.value = data;
        nameController.text = data.name;
        phoneController.text = data.phone ?? '';
      },
    );
    isLoading.value = false;
  }

  Future<void> updateProfile() async {
    isLoading.value = true;
    final result = await updateProfileUseCase(UpdateProfileParams(
      name: nameController.text,
      phone: phoneController.text.isEmpty ? null : phoneController.text,
    ));
    result.fold(
      (failure) => Get.snackbar('خطأ', failure.message),
      (data) {
        profile.value = data;
        Get.back();
        Get.snackbar('نجاح', 'تم تحديث الملف الشخصي!', backgroundColor: Colors.green.shade100);
      },
    );
    isLoading.value = false;
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}
