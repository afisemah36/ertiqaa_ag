import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../core/utils/responsive_layout.dart';
import '../controllers/auth_controller.dart';

/// قائمة الدول مع أكواد الاتصال والعلم (مستخدمة للجنسية / دولة الإقامة / كود الهاتف)
class _CountryData {
  final String nameAr;
  final String flag;
  final String dialCode;
  const _CountryData(this.nameAr, this.flag, this.dialCode);
}

const List<_CountryData> _kCountries = [
  // الدول العربية
  _CountryData('الأردن', '🇯🇴', '+962'),
  _CountryData('الإمارات', '🇦🇪', '+971'),
  _CountryData('البحرين', '🇧🇭', '+973'),
  _CountryData('الجزائر', '🇩🇿', '+213'),
  _CountryData('السعودية', '🇸🇦', '+966'),
  _CountryData('السودان', '🇸🇩', '+249'),
  _CountryData('الصومال', '🇸🇴', '+252'),
  _CountryData('العراق', '🇮🇶', '+964'),
  _CountryData('الكويت', '🇰🇼', '+965'),
  _CountryData('المغرب', '🇲🇦', '+212'),
  _CountryData('اليمن', '🇾🇪', '+967'),
  _CountryData('تونس', '🇹🇳', '+216'),
  _CountryData('جزر القمر', '🇰🇲', '+269'),
  _CountryData('جيبوتي', '🇩🇯', '+253'),
  _CountryData('سوريا', '🇸🇾', '+963'),
  _CountryData('عُمان', '🇴🇲', '+968'),
  _CountryData('فلسطين', '🇵🇸', '+970'),
  _CountryData('قطر', '🇶🇦', '+974'),
  _CountryData('لبنان', '🇱🇧', '+961'),
  _CountryData('ليبيا', '🇱🇾', '+218'),
  _CountryData('مصر', '🇪🇬', '+20'),
  _CountryData('موريتانيا', '🇲🇷', '+222'),

  // أفريقيا (غير العربية)
  _CountryData('إثيوبيا', '🇪🇹', '+251'),
  _CountryData('إريتريا', '🇪🇷', '+291'),
  _CountryData('أنغولا', '🇦🇴', '+244'),
  _CountryData('أوغندا', '🇺🇬', '+256'),
  _CountryData('بنين', '🇧🇯', '+229'),
  _CountryData('بوركينا فاسو', '🇧🇫', '+226'),
  _CountryData('بوتسوانا', '🇧🇼', '+267'),
  _CountryData('بوروندي', '🇧🇮', '+257'),
  _CountryData('تشاد', '🇹🇩', '+235'),
  _CountryData('تنزانيا', '🇹🇿', '+255'),
  _CountryData('توغو', '🇹🇬', '+228'),
  _CountryData('جنوب أفريقيا', '🇿🇦', '+27'),
  _CountryData('جنوب السودان', '🇸🇸', '+211'),
  _CountryData('الرأس الأخضر', '🇨🇻', '+238'),
  _CountryData('رواندا', '🇷🇼', '+250'),
  _CountryData('زامبيا', '🇿🇲', '+260'),
  _CountryData('زيمبابوي', '🇿🇼', '+263'),
  _CountryData('ساحل العاج', '🇨🇮', '+225'),
  _CountryData('السنغال', '🇸🇳', '+221'),
  _CountryData('سيراليون', '🇸🇱', '+232'),
  _CountryData('سيشل', '🇸🇨', '+248'),
  _CountryData('غابون', '🇬🇦', '+241'),
  _CountryData('غامبيا', '🇬🇲', '+220'),
  _CountryData('غانا', '🇬🇭', '+233'),
  _CountryData('غينيا', '🇬🇳', '+224'),
  _CountryData('غينيا الاستوائية', '🇬🇶', '+240'),
  _CountryData('غينيا بيساو', '🇬🇼', '+245'),
  _CountryData('الكاميرون', '🇨🇲', '+237'),
  _CountryData('كينيا', '🇰🇪', '+254'),
  _CountryData('الكونغو', '🇨🇬', '+242'),
  _CountryData('الكونغو الديمقراطية', '🇨🇩', '+243'),
  _CountryData('ليبيريا', '🇱🇷', '+231'),
  _CountryData('ليسوتو', '🇱🇸', '+266'),
  _CountryData('مالاوي', '🇲🇼', '+265'),
  _CountryData('مالي', '🇲🇱', '+223'),
  _CountryData('مدغشقر', '🇲🇬', '+261'),
  _CountryData('موريشيوس', '🇲🇺', '+230'),
  _CountryData('موزمبيق', '🇲🇿', '+258'),
  _CountryData('ناميبيا', '🇳🇦', '+264'),
  _CountryData('النيجر', '🇳🇪', '+227'),
  _CountryData('نيجيريا', '🇳🇬', '+234'),

  // آسيا
  _CountryData('أذربيجان', '🇦🇿', '+994'),
  _CountryData('أرمينيا', '🇦🇲', '+374'),
  _CountryData('أفغانستان', '🇦🇫', '+93'),
  _CountryData('إندونيسيا', '🇮🇩', '+62'),
  _CountryData('أوزبكستان', '🇺🇿', '+998'),
  _CountryData('إيران', '🇮🇷', '+98'),
  _CountryData('باكستان', '🇵🇰', '+92'),
  _CountryData('بنغلاديش', '🇧🇩', '+880'),
  _CountryData('بروناي', '🇧🇳', '+673'),
  _CountryData('تايلاند', '🇹🇭', '+66'),
  _CountryData('تركمانستان', '🇹🇲', '+993'),
  _CountryData('تركيا', '🇹🇷', '+90'),
  _CountryData('جورجيا', '🇬🇪', '+995'),
  _CountryData('سنغافورة', '🇸🇬', '+65'),
  _CountryData('سريلانكا', '🇱🇰', '+94'),
  _CountryData('الصين', '🇨🇳', '+86'),
  _CountryData('طاجيكستان', '🇹🇯', '+992'),
  _CountryData('الفلبين', '🇵🇭', '+63'),
  _CountryData('فيتنام', '🇻🇳', '+84'),
  _CountryData('قيرغيزستان', '🇰🇬', '+996'),
  _CountryData('كازاخستان', '🇰🇿', '+7'),
  _CountryData('كمبوديا', '🇰🇭', '+855'),
  _CountryData('كوريا الجنوبية', '🇰🇷', '+82'),
  _CountryData('لاوس', '🇱🇦', '+856'),
  _CountryData('ماليزيا', '🇲🇾', '+60'),
  _CountryData('المالديف', '🇲🇻', '+960'),
  _CountryData('منغوليا', '🇲🇳', '+976'),
  _CountryData('ميانمار', '🇲🇲', '+95'),
  _CountryData('نيبال', '🇳🇵', '+977'),
  _CountryData('الهند', '🇮🇳', '+91'),
  _CountryData('اليابان', '🇯🇵', '+81'),

  // أوروبا
  _CountryData('ألبانيا', '🇦🇱', '+355'),
  _CountryData('ألمانيا', '🇩🇪', '+49'),
  _CountryData('أيرلندا', '🇮🇪', '+353'),
  _CountryData('أيسلندا', '🇮🇸', '+354'),
  _CountryData('إسبانيا', '🇪🇸', '+34'),
  _CountryData('إيطاليا', '🇮🇹', '+39'),
  _CountryData('البرتغال', '🇵🇹', '+351'),
  _CountryData('بلجيكا', '🇧🇪', '+32'),
  _CountryData('بلغاريا', '🇧🇬', '+359'),
  _CountryData('البوسنة والهرسك', '🇧🇦', '+387'),
  _CountryData('بولندا', '🇵🇱', '+48'),
  _CountryData('التشيك', '🇨🇿', '+420'),
  _CountryData('الدنمارك', '🇩🇰', '+45'),
  _CountryData('رومانيا', '🇷🇴', '+40'),
  _CountryData('روسيا', '🇷🇺', '+7'),
  _CountryData('سلوفاكيا', '🇸🇰', '+421'),
  _CountryData('سلوفينيا', '🇸🇮', '+386'),
  _CountryData('السويد', '🇸🇪', '+46'),
  _CountryData('سويسرا', '🇨🇭', '+41'),
  _CountryData('صربيا', '🇷🇸', '+381'),
  _CountryData('فرنسا', '🇫🇷', '+33'),
  _CountryData('فنلندا', '🇫🇮', '+358'),
  _CountryData('كرواتيا', '🇭🇷', '+385'),
  _CountryData('كوسوفو', '🇽🇰', '+383'),
  _CountryData('لوكسمبورغ', '🇱🇺', '+352'),
  _CountryData('مقدونيا الشمالية', '🇲🇰', '+389'),
  _CountryData('المملكة المتحدة', '🇬🇧', '+44'),
  _CountryData('النرويج', '🇳🇴', '+47'),
  _CountryData('النمسا', '🇦🇹', '+43'),
  _CountryData('هولندا', '🇳🇱', '+31'),
  _CountryData('اليونان', '🇬🇷', '+30'),

  // أمريكا الشمالية
  _CountryData('كندا', '🇨🇦', '+1'),
  _CountryData('المكسيك', '🇲🇽', '+52'),
  _CountryData('الولايات المتحدة', '🇺🇸', '+1'),

  // أمريكا الجنوبية والوسطى
  _CountryData('الأرجنتين', '🇦🇷', '+54'),
  _CountryData('البرازيل', '🇧🇷', '+55'),
  _CountryData('بنما', '🇵🇦', '+507'),
  _CountryData('بيرو', '🇵🇪', '+51'),
  _CountryData('تشيلي', '🇨🇱', '+56'),
  _CountryData('كوبا', '🇨🇺', '+53'),
  _CountryData('كولومبيا', '🇨🇴', '+57'),
  _CountryData('فنزويلا', '🇻🇪', '+58'),

  // أوقيانوسيا
  _CountryData('أستراليا', '🇦🇺', '+61'),
  _CountryData('نيوزيلندا', '🇳🇿', '+64'),
];

/// صفحة إنشاء حساب جديد
class RegisterPage extends GetView<AuthController> {
  const RegisterPage({super.key});

  // Décoration commune pour tous les champs
  InputDecoration _fieldDecoration(BuildContext context, {
    required String label,
    required IconData icon,
    String? hint,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
    );
  }

  // Ouvre le dialog de sélection de pays
  Future<_CountryData?> _showCountryPicker(BuildContext context, {bool showDialCode = false}) async {
    final searchCtrl = TextEditingController();
    final filtered = _kCountries.obs;

    return showDialog<_CountryData>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('اختر الدولة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: ResponsiveHelper.sp(context, 18))),
          contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          content: SizedBox(
            width: double.maxFinite,
            height: ResponsiveHelper.value<double>(context, phone: 400, tablet7: 500, tablet10: 550),
            child: Column(
              children: [
                TextField(
                  controller: searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'بحث...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  onChanged: (q) {
                    filtered.value = _kCountries
                        .where((c) => c.nameAr.contains(q))
                        .toList();
                  },
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Obx(() => ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      return ListTile(
                        leading: Text(c.flag, style: TextStyle(fontSize: ResponsiveHelper.sp(context, 24))),
                        title: Text(c.nameAr, style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14))),
                        trailing: showDialCode
                            ? Text(c.dialCode, style: TextStyle(color: AppTheme.primaryColor, fontSize: ResponsiveHelper.sp(context, 14)))
                            : null,
                        onTap: () => Navigator.of(ctx).pop(c),
                      );
                    },
                  )),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTabletScreen = ResponsiveHelper.isTablet(context);
    
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: ResponsiveFormBox(
            child: Padding(
              padding: ResponsiveHelper.scaledAllPadding(context, 24),
              child: Form(
                key: controller.registerFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 28)),

                    // الاسم باللغة العربية
                    _buildNameField(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),

                    // الجنسية + دولة الإقامة (côte-à-côte sur tablette)
                    if (isTabletScreen)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildNationalityField(context)),
                          SizedBox(width: ResponsiveHelper.wp(context, 12)),
                          Expanded(child: _buildResidenceCountryField(context)),
                        ],
                      )
                    else ...[
                      _buildNationalityField(context),
                      SizedBox(height: ResponsiveHelper.wp(context, 16)),
                      _buildResidenceCountryField(context),
                    ],
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),

                    // رقم الجوال + كود الدولة
                    _buildPhoneWithCodeField(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),

                    // البريد الإلكتروني
                    _buildEmailField(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),

                    // تاريخ الميلاد + الجنس (côte-à-côte sur tablette)
                    if (isTabletScreen)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildBirthDateField(context)),
                          SizedBox(width: ResponsiveHelper.wp(context, 12)),
                          Expanded(child: _buildGenderField(context)),
                        ],
                      )
                    else ...[
                      _buildBirthDateField(context),
                      SizedBox(height: ResponsiveHelper.wp(context, 16)),
                      _buildGenderField(context),
                    ],
                    SizedBox(height: ResponsiveHelper.wp(context, 16)),

                    // كلمة المرور + تأكيد كلمة المرور (côte-à-côte sur tablette)
                    if (isTabletScreen)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildPasswordField(context)),
                          SizedBox(width: ResponsiveHelper.wp(context, 12)),
                          Expanded(child: _buildConfirmPasswordField(context)),
                        ],
                      )
                    else ...[
                      _buildPasswordField(context),
                      SizedBox(height: ResponsiveHelper.wp(context, 16)),
                      _buildConfirmPasswordField(context),
                    ],
                    SizedBox(height: ResponsiveHelper.wp(context, 32)),

                    _buildRegisterButton(context),
                    SizedBox(height: ResponsiveHelper.wp(context, 24)),
                    _buildLoginLink(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.createAccount,
          style: TextStyle(
            fontSize: ResponsiveHelper.sp(context, 28),
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: ResponsiveHelper.wp(context, 8)),
        Text(
          'ابدأ رحلة التعلم اليوم',
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14), color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  /// الاسم باللغة العربية
  Widget _buildNameField(BuildContext context) {
    return TextFormField(
      controller: controller.nameController,
      validator: controller.validateName,
      textDirection: TextDirection.rtl,
      style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
      decoration: _fieldDecoration(context,
        label: 'الاسم باللغة العربية',
        icon: Icons.person_outline,
        hint: 'مثال: محمد أحمد',
      ),
    );
  }

  /// الجنسية — dropdown picker
  Widget _buildNationalityField(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await _showCountryPicker(context, showDialCode: true);
        if (result != null) {
          controller.selectedNationality.value = result.nameAr;
          controller.selectedPhoneCode.value = result.dialCode;
          controller.selectedResidenceCountry.value = result.nameAr;
        }
      },
      child: AbsorbPointer(
        child: TextFormField(
          controller: controller.nationalityDisplayController,
          readOnly: true,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          validator: (_) => controller.selectedNationality.value.isEmpty
              ? 'يرجى اختيار الجنسية'
              : null,
          decoration: _fieldDecoration(context,
            label: 'الجنسية',
            icon: Icons.flag_outlined,
            hint: 'اختر جنسيتك',
            suffix: const Icon(Icons.arrow_drop_down),
          ),
        ),
      ),
    );
  }

  /// دولة الإقامة — dropdown picker
  Widget _buildResidenceCountryField(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final result = await _showCountryPicker(context, showDialCode: true);
        if (result != null) {
          controller.selectedResidenceCountry.value = result.nameAr;
          controller.selectedPhoneCode.value = result.dialCode;
        }
      },
      child: AbsorbPointer(
        child: TextFormField(
          controller: controller.residenceCountryDisplayController,
          readOnly: true,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          validator: (_) => controller.selectedResidenceCountry.value.isEmpty
              ? 'يرجى اختيار دولة الإقامة'
              : null,
          decoration: _fieldDecoration(context,
            label: 'دولة الإقامة',
            icon: Icons.location_city_outlined,
            hint: 'اختر دولة إقامتك',
            suffix: const Icon(Icons.arrow_drop_down),
          ),
        ),
      ),
    );
  }

  /// رقم الجوال + كود الدولة (واتساب)
  Widget _buildPhoneWithCodeField(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // كود الدولة
        Obx(() => GestureDetector(
              onTap: () async {
                final result = await _showCountryPicker(context, showDialCode: true);
                if (result != null) {
                  controller.selectedPhoneCode.value = result.dialCode;
                }
              },
              child: Container(
                height: ResponsiveHelper.value<double>(context, phone: 58, tablet7: 62, tablet10: 66),
                padding: ResponsiveHelper.scaledSymmetricPadding(context, horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.selectedPhoneCode.value,
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(context, 15),
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
              ),
            )),
        SizedBox(width: ResponsiveHelper.wp(context, 8)),
        // رقم الهاتف
        Expanded(
          child: TextFormField(
            controller: controller.phoneController,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'رقم الجوال مطلوب';
              }
              if (v.trim().length < 7) {
                return 'رقم الجوال غير صحيح';
              }
              return null;
            },
            decoration: _fieldDecoration(context,
              label: 'رقم الجوال (واتساب)',
              icon: Icons.phone_outlined,
              hint: '5XXXXXXXX',
            ),
          ),
        ),
      ],
    );
  }

  /// البريد الإلكتروني
  Widget _buildEmailField(BuildContext context) {
    return TextFormField(
      controller: controller.emailController,
      keyboardType: TextInputType.emailAddress,
      validator: controller.validateEmail,
      textDirection: TextDirection.ltr,
      style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
      decoration: _fieldDecoration(context,
        label: AppStrings.email,
        icon: Icons.email_outlined,
        hint: 'example@email.com',
      ),
    );
  }

  /// تاريخ الميلاد — date picker
  Widget _buildBirthDateField(BuildContext context) {
    return Obx(() => GestureDetector(
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime(now.year - 18, now.month, now.day),
              firstDate: DateTime(1940),
              lastDate: DateTime(now.year - 10),
              helpText: 'اختر تاريخ الميلاد',
              cancelText: 'إلغاء',
              confirmText: 'تأكيد',
            );
            if (picked != null) {
              controller.selectedBirthDate.value =
                  DateFormat('yyyy-MM-dd').format(picked);
            }
          },
          child: AbsorbPointer(
            child: TextFormField(
              readOnly: true,
              style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
              validator: (_) => controller.selectedBirthDate.value.isEmpty
                  ? 'يرجى اختيار تاريخ الميلاد'
                  : null,
              decoration: _fieldDecoration(context,
                label: 'تاريخ الميلاد',
                icon: Icons.cake_outlined,
                suffix: const Icon(Icons.calendar_today_outlined, size: 18),
              ).copyWith(
                labelText: controller.selectedBirthDate.value.isEmpty
                    ? 'تاريخ الميلاد'
                    : controller.selectedBirthDate.value,
              ),
            ),
          ),
        ));
  }

  /// الجنس — radio buttons (ذكر / أنثى)
  Widget _buildGenderField(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedGender.value;

      return FormField<String>(
        validator: (_) =>
            controller.selectedGender.value.isEmpty ? 'يرجى اختيار الجنس' : null,
        builder: (state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Label
              Padding(
                padding: EdgeInsets.only(bottom: ResponsiveHelper.wp(context, 8)),
                child: Row(
                  children: [
                    Icon(Icons.wc_outlined,
                        size: ResponsiveHelper.iconSize(context, 20), color: AppTheme.primaryColor),
                    SizedBox(width: ResponsiveHelper.wp(context, 8)),
                    Text(
                      'الجنس',
                      style: TextStyle(
                        fontSize: ResponsiveHelper.sp(context, 14),
                        color: state.hasError
                            ? Colors.red
                            : AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Buttons row
              Row(
                children: [
                  _genderOption(
                    context: context,
                    label: 'ذكر',
                    value: 'male',
                    selected: selected,
                    icon: Icons.male,
                    state: state,
                  ),
                  SizedBox(width: ResponsiveHelper.wp(context, 12)),
                  _genderOption(
                    context: context,
                    label: 'أنثى',
                    value: 'female',
                    selected: selected,
                    icon: Icons.female,
                    state: state,
                  ),
                ],
              ),
              // Validation error
              if (state.hasError)
                Padding(
                  padding: EdgeInsets.only(top: ResponsiveHelper.wp(context, 6), right: 4),
                  child: Text(
                    state.errorText!,
                    style: TextStyle(color: Colors.red, fontSize: ResponsiveHelper.sp(context, 12)),
                  ),
                ),
            ],
          );
        },
      );
    });
  }

  Widget _genderOption({
    required BuildContext context,
    required String label,
    required String value,
    required String selected,
    required IconData icon,
    required FormFieldState state,
  }) {
    final isSelected = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.selectedGender.value = value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: ResponsiveHelper.value<double>(context, phone: 52, tablet7: 58, tablet10: 62),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryColor.withOpacity(0.1)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primaryColor
                  : state.hasError
                      ? Colors.red
                      : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: ResponsiveHelper.iconSize(context, 20),
                color: isSelected
                    ? AppTheme.primaryColor
                    : Colors.grey.shade500,
              ),
              SizedBox(width: ResponsiveHelper.wp(context, 6)),
              Text(
                label,
                style: TextStyle(
                  fontSize: ResponsiveHelper.sp(context, 15),
                  fontWeight: isSelected
                      ? FontWeight.w700
                      : FontWeight.w400,
                  color: isSelected
                      ? AppTheme.primaryColor
                      : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// كلمة المرور
  Widget _buildPasswordField(BuildContext context) {
    return Obx(() => TextFormField(
          controller: controller.passwordController,
          obscureText: !controller.isPasswordVisible.value,
          validator: controller.validatePassword,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          decoration: _fieldDecoration(context,
            label: AppStrings.password,
            icon: Icons.lock_outline,
            hint: '••••••••',
            suffix: IconButton(
              icon: Icon(
                controller.isPasswordVisible.value
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: controller.togglePasswordVisibility,
            ),
          ),
        ));
  }

  /// تأكيد كلمة المرور
  Widget _buildConfirmPasswordField(BuildContext context) {
    return Obx(() => TextFormField(
          controller: controller.confirmPasswordController,
          obscureText: !controller.isConfirmPasswordVisible.value,
          validator: controller.validateConfirmPassword,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: ResponsiveHelper.sp(context, 14)),
          decoration: _fieldDecoration(context,
            label: AppStrings.confirmPassword,
            icon: Icons.lock_outline,
            hint: '••••••••',
            suffix: IconButton(
              icon: Icon(
                controller.isConfirmPasswordVisible.value
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: controller.toggleConfirmPasswordVisibility,
            ),
          ),
        ));
  }

  Widget _buildRegisterButton(BuildContext context) {
    return Obx(() => SizedBox(
          height: ResponsiveHelper.value<double>(context, phone: 56, tablet7: 60, tablet10: 64),
          child: ElevatedButton(
            onPressed: controller.isLoading.value ? null : controller.register,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: controller.isLoading.value
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    AppStrings.createAccount,
                    style: TextStyle(
                      fontSize: ResponsiveHelper.sp(context, 16),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ));
  }

  Widget _buildLoginLink(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          AppStrings.alreadyHaveAccount,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: ResponsiveHelper.sp(context, 14)),
        ),
        TextButton(
          onPressed: () => Get.back(),
          child: Text(
            AppStrings.loginNow,
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: ResponsiveHelper.sp(context, 14),
            ),
          ),
        ),
      ],
    );
  }
}
