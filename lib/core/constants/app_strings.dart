/// Arabic Strings - النصوص العربية
/// Centralized Arabic text for the entire app

class AppStrings {
  AppStrings._();

  // ===== App General =====
  static const String appName = 'ارتقاء';
  static const String loading = 'جاري التحميل...';
  static const String error = 'خطأ';
  static const String success = 'نجاح';
  static const String cancel = 'إلغاء';
  static const String confirm = 'تأكيد';
  static const String save = 'حفظ';
  static const String delete = 'حذف';
  static const String edit = 'تعديل';
  static const String back = 'رجوع';
  static const String next = 'التالي';
  static const String previous = 'السابق';
  static const String search = 'بحث';
  static const String filter = 'تصفية';
  static const String all = 'الكل';
  static const String retry = 'إعادة المحاولة';
  static const String close = 'إغلاق';
  static const String yes = 'نعم';
  static const String no = 'لا';

  // ===== Authentication - المصادقة =====
  static const String login = 'تسجيل الدخول';
  static const String register = 'إنشاء حساب';
  static const String logout = 'تسجيل الخروج';
  static const String email = 'البريد الإلكتروني';
  static const String password = 'كلمة المرور';
  static const String confirmPassword = 'تأكيد كلمة المرور';
  static const String forgotPassword = 'نسيت كلمة المرور؟';
  static const String resetPassword = 'إعادة تعيين كلمة المرور';
  static const String sendResetLink = 'إرسال رابط الإعادة';
  static const String fullName = 'الاسم الكامل';
  static const String phoneNumber = 'رقم الهاتف';
  static const String createAccount = 'إنشاء حساب جديد';
  static const String alreadyHaveAccount = 'لديك حساب بالفعل؟';
  static const String dontHaveAccount = 'ليس لديك حساب؟';
  static const String loginNow = 'سجل الدخول الآن';
  static const String registerNow = 'سجل الآن';
  static const String welcomeBack = 'مرحباً بعودتك!';
  static const String enterCredentials = 'أدخل بياناتك للدخول';
  static const String loginSuccess = 'تم تسجيل الدخول بنجاح';
  static const String registerSuccess = 'تم إنشاء الحساب بنجاح';
  static const String resetLinkSent = 'تم إرسال رابط إعادة التعيين';
  static const String invalidEmail = 'البريد الإلكتروني غير صالح';
  static const String invalidPassword = 'كلمة المرور قصيرة جداً';
  static const String passwordsNotMatch = 'كلمات المرور غير متطابقة';
  static const String fieldRequired = 'هذا الحقل مطلوب';

  // ===== Navigation - التنقل =====
  static const String home = 'الرئيسية';
  static const String myCourses = 'برنامجي';
  static const String profile = 'الملف الشخصي';
  static const String settings = 'الإعدادات';
  static const String notifications = 'الإشعارات';
  static const String certificates = 'الشهادات';
  static const String support = 'الدعم';

  // ===== Dashboard - لوحة التحكم =====
  static const String dashboard = 'لوحة التحكم';
  static const String hello = 'مرحباً';
  static const String overallProgress = 'التقدم العام';
  static const String enrolledCourses = 'الدورات المسجلة';
  static const String completedCourses = 'الدورات المكتملة';
  static const String certificatesEarned = 'الشهادات المحصلة';
  static const String pendingExams = 'الاختبارات المعلقة';
  static const String continueWhere = 'تابع من حيث توقفت';
  static const String almostDone = 'قاربت على الإنهاء! 🎯';
  static const String finishCourse = 'إنهاء';
  static const String learningTime = 'وقت التعلم';
  static const String thisWeek = 'هذا الأسبوع';
  static const String upcomingSession = 'المقرر القادم';
  static const String quickActions = 'إجراءات سريعة';
  static const String sessions = 'المقررات';
  static const String formations = 'الدورات';
  static const String quiz = 'اختبار';
  static const String keepUpGreatWork = 'استمر بالعمل الرائع! 🎯';

  // ===== Formations - الدورات =====
  static const String availableCourses = 'الدورات المتاحة';
  static const String courseDetails = 'تفاصيل الدورة';
  static const String enrollNow = 'سجل الآن';
  static const String enrolled = 'مسجل';
  static const String category = 'الفئة';
  static const String duration = 'المدة';
  static const String price = 'السعر';
  static const String free = 'مجاني';
  static const String students = 'طالب';
  static const String rating = 'التقييم';
  static const String instructor = 'الشيخ';
  static const String objectives = 'الأهداف';
  static const String curriculum = 'المنهج';
  static const String reviews = 'التقييمات';
  static const String searchCourses = 'ابحث عن دورة...';
  static const String noCourses = 'لا توجد دورات';
  static const String enrollmentSuccess = 'تم التسجيل بنجاح!';

  // ===== Sessions - الجلسات =====
  static const String courseContent = 'محتوى الدورة';
  static const String yourProgress = 'تقدمك';
  static const String completed = 'مكتمل';
  static const String remaining = 'متبقي';
  static const String totalMinutes = 'دقيقة إجمالية';
  static const String resume = 'استئناف';
  static const String continueSession = 'متابعة';
  static const String markComplete = 'تحديد كمكتمل';
  static const String sessionComplete = 'تم إكمال المقرر!';
  static const String goToNextSession = 'الانتقال للمقرر التالي؟';
  static const String stayHere = 'البقاء هنا';
  static const String nextSession = 'المقرر التالي';
  static const String congratulations = 'تهانينا! 🎉';
  static const String allSessionsComplete = 'أكملت جميع المقررات!';
  static const String videoContent = 'محتوى فيديو';
  static const String pdfContent = 'محتوى PDF';
  static const String audioContent = 'محتوى صوتي';
  static const String exerciseContent = 'تمرين';
  static const String downloadMaterials = 'تحميل المواد';

  // ===== Modules - الوحدات =====
  static const String module = 'وحدة';
  static const String modules = 'الوحدات';
  static const String locked = 'مقفل';
  static const String unlocked = 'مفتوح';
  static const String completeToUnlock = 'أكمل الوحدة السابقة للفتح';

  // ===== Quiz - الاختبارات =====
  static const String quizzes = 'الاختبارات';
  static const String startQuiz = 'بدء الاختبار';
  static const String submitQuiz = 'إرسال الإجابات';
  static const String quizResult = 'نتيجة الاختبار';
  static const String yourScore = 'نتيجتك';
  static const String passed = 'نجحت! ✓';
  static const String failed = 'لم تنجح';
  static const String tryAgain = 'حاول مرة أخرى';
  static const String correctAnswers = 'الإجابات الصحيحة';
  static const String totalQuestions = 'إجمالي الأسئلة';
  static const String timeSpent = 'الوقت المستغرق';
  static const String passingScore = 'درجة النجاح';
  static const String required = 'مطلوب';
  static const String question = 'سؤال';
  static const String of_ = 'من';
  static const String trueOption = 'صحيح';
  static const String falseOption = 'خطأ';
  static const String yourAnswer = 'إجابتك:';
  static const String typeAnswer = 'اكتب إجابتك هنا...';
  static const String answerSaved = 'تم حفظ الإجابة';
  static const String exitQuiz = 'الخروج من الاختبار?';
  static const String exitQuizMessage = 'سيتم فقدان تقدمك';
  static const String submitQuizConfirm = 'هل أنت متأكد من الإرسال?';
  static const String notAllAnswered = 'لم تجب على جميع الأسئلة';
  static const String minutes = 'دقائق';
  static const String retakeQuiz = 'إعادة الاختبار';

  // ===== Profile - الملف الشخصي =====
  static const String editProfile = 'تعديل الملف الشخصي';
  static const String personalInfo = 'المعلومات الشخصية';
  static const String changePassword = 'تغيير كلمة المرور';
  static const String currentPassword = 'كلمة المرور الحالية';
  static const String newPassword = 'كلمة المرور الجديدة';
  static const String updateSuccess = 'تم التحديث بنجاح';
  static const String memberSince = 'عضو منذ';

  // ===== Settings - الإعدادات =====
  static const String language = 'اللغة';
  static const String darkMode = 'الوضع الداكن';
  static const String notificationSettings = 'إعدادات الإشعارات';
  static const String pushNotifications = 'الإشعارات الفورية';
  static const String emailNotifications = 'إشعارات البريد';
  static const String about = 'حول التطبيق';
  static const String privacyPolicy = 'سياسة الخصوصية';
  static const String termsOfService = 'شروط الخدمة';
  static const String version = 'الإصدار';
  static const String logoutConfirm = 'هل تريد تسجيل الخروج?';

  // ===== Notifications - الإشعارات =====
  static const String noNotifications = 'لا توجد إشعارات';
  static const String markAllRead = 'تحديد الكل كمقروء';
  static const String newNotification = 'إشعار جديد';

  // ===== Certificates - الشهادات =====
  static const String myCertificates = 'شهاداتي';
  static const String noCertificates = 'لا توجد شهادات بعد';
  static const String downloadCertificate = 'تحميل الشهادة';
  static const String shareCertificate = 'مشاركة الشهادة';
  static const String earnedOn = 'حصلت عليها في';

  // ===== Support - الدعم =====
  static const String helpCenter = 'مركز المساعدة';
  static const String contactUs = 'تواصل معنا';
  static const String faq = 'الأسئلة الشائعة';
  static const String chat = 'محادثة';
  static const String announcements = 'الإعلانات';

  // ===== Time & Date =====
  static const String today = 'اليوم';
  static const String yesterday = 'أمس';
  static const String tomorrow = 'غداً';
  static const String hours = 'ساعات';
  static const String mins = 'دقائق';
  
  // ===== Today's Session - مقرر اليوم =====
  static const String todaysSession = 'مقرر اليوم';
  static const String noSessionToday = 'لا يوجد مقرر مجدول اليوم';
  static const String startNow = 'ابدأ الآن';
  static const String continueNow = 'تابع الآن';
  static const String sessionResources = 'موارد المقرر';
  static const String pdfDocuments = 'ملفات PDF';
  static const String videoResources = 'مقاطع الفيديو';
  static const String audioResources = 'المحتوى الصوتي';
  static const String primaryResource = 'أساسي';
  static const String open = 'فتح';
  static const String download = 'تحميل';

  // ===== Remember Me - تذكرني =====
  static const String rememberMe = 'تذكرني';

  // ===== Calendar - التقويم =====
  static const String calendar = 'التقويم';
  static const String noSessionsOnDate = 'لا توجد مقررات في هذا التاريخ';

  // ===== Session Questions - أسئلة المقرر =====
  static const String sessionQuestions = 'أسئلة المقرر';

  // ===== Exercises - التمارين =====
  static const String exercisesQCM = 'أسئلة المقرر';

  // ===== Tests & Exams - الفروض والاختبارات =====
  static const String exams = 'الاختبارات';
  static const String testsAndExams = 'الفروض والاختبارات';
  static const String noExams = 'لا توجد اختبارات';
  static const String startExam = 'بدء الاختبار';
  static const String examResult = 'نتيجة الاختبار';

  // ===== Video Course Links - روابط فيديوهات الدروس =====
  static const String courseVideoLinks = 'فيديوهات الدرس';
  static const String watchVideo = 'مشاهدة';
  static const String noVideosAvailable = 'لا توجد فيديوهات متاحة';
  static const String video = 'فيديو';
  static const String openingVideo = 'جاري فتح الفيديو...';
  
  // ===== PDF Section - ملفات الدرس =====
  static const String coursePdfFiles = 'ملفات الدرس';
  static const String openPdf = 'فتح';
  static const String openingPdf = 'جاري فتح الملف...';
  
  // ===== Audio Section - صوتيات الدرس =====
  static const String courseAudioFiles = 'صوتيات الدرس';
  static const String playAudio = 'تشغيل';
  static const String openingAudio = 'جاري تشغيل الصوت...';
  
  // ===== Calendar & Schedule - التقويم =====
  static const String schedule = 'التقويم';
  static const String courseDay = 'يوم دراسي';
  static const String testDay = 'يوم اختبار';
  
  // Session status for calendar
  static const String futureSession = 'مقرر قادم';
  static const String validatedSession = 'مقرر منجز';
  static const String notValidatedSession = 'مقرر غير منجز';

  // Test status for calendar
  static const String futureTest = 'اختبار قادم';
  static const String validatedTest = 'اختبار ناجح';
  static const String failedTest = 'اختبار غير ناجح';
}

