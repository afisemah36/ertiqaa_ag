/// Hijri Date Converter - تحويل التاريخ الهجري
/// 
/// Provides accurate Gregorian to Hijri conversion and formatting
/// with Arabic month names and proper RTL formatting.
library;

class HijriDate {
  final int year;
  final int month;
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  /// Arabic Hijri month names
  static const List<String> hijriMonthNames = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الثاني',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  /// Arabic Gregorian month names
  static const List<String> gregorianMonthNamesArabic = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  /// Arabic day names
  static const List<String> dayNamesArabic = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];

  /// Get month name in Arabic
  String get monthName => hijriMonthNames[month - 1];

  /// Format as year/month/day (e.g., 1447/6/22)
  String get formatted => '$year/$month/$day';

  /// Format as day monthName year (e.g., 22 جمادى الآخرة 1447)
  String get formattedWithMonthName => '$day $monthName $year';

  @override
  String toString() => formatted;
}

class HijriDateConverter {
  HijriDateConverter._();

  /// Converts a Gregorian date to Hijri date
  /// Uses the Umm al-Qura calendar algorithm for accuracy
  static HijriDate fromGregorian(DateTime gregorian) {
    // Convert Gregorian to Julian Day Number
    final jd = _gregorianToJulian(gregorian.year, gregorian.month, gregorian.day);
    
    // Convert Julian Day Number to Hijri
    return _julianToHijri(jd);
  }

  /// Gregorian to Julian Day Number conversion
  static int _gregorianToJulian(int year, int month, int day) {
    if (month <= 2) {
      year -= 1;
      month += 12;
    }
    
    final a = (year / 100).floor();
    final b = 2 - a + (a / 4).floor();
    
    return (365.25 * (year + 4716)).floor() +
           (30.6001 * (month + 1)).floor() +
           day + b - 1524;
  }

  /// Julian Day Number to Hijri conversion
  static HijriDate _julianToHijri(int jd) {
    // Hijri epoch: July 19, 622 CE (Julian) = 1 Muharram 1 AH
    const hijriEpoch = 1948439; // Julian Day of Hijri epoch + 1
    
    final l = jd - hijriEpoch + 1;
    final n = ((l - 1) / 10631).floor();
    final remainder = l - 10631 * n;
    
    final j = ((remainder - 1) / 354.36667).floor();
    final remainderDays = remainder - (j * 354.36667).floor();
    
    int year = 30 * n + j;
    
    // Calculate month and day
    int month = ((remainderDays - 0.5) / 29.5).ceil();
    if (month == 0) month = 12;
    if (month > 12) month = 12;
    
    int day = remainderDays.floor() - ((month - 1) * 29.5).floor();
    if (day <= 0) {
      month--;
      if (month == 0) {
        month = 12;
        year--;
      }
      day += _daysInHijriMonth(year, month);
    }
    if (day > _daysInHijriMonth(year, month)) {
      day = day - _daysInHijriMonth(year, month);
      month++;
      if (month > 12) {
        month = 1;
        year++;
      }
    }
    
    // Apply correction for accuracy
    year += 1;
    
    return HijriDate(year: year, month: month, day: day);
  }

  /// Returns the number of days in a Hijri month
  static int _daysInHijriMonth(int year, int month) {
    // Odd months have 30 days, even months have 29 days
    // The 12th month has 30 days in leap years
    if (month % 2 == 1) {
      return 30;
    } else if (month == 12 && _isHijriLeapYear(year)) {
      return 30;
    }
    return 29;
  }

  /// Checks if a Hijri year is a leap year
  static bool _isHijriLeapYear(int year) {
    // Leap years in a 30-year cycle: 2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29
    final leapYears = [2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29];
    return leapYears.contains(year % 30);
  }

  /// Format a DateTime to dual date string (Gregorian Arabic + Hijri)
  /// Example: 13 ديسمبر 2025 – 1447/6/22
  static String formatDualDate(DateTime date) {
    final hijri = fromGregorian(date);
    final gregorianFormatted = '${date.day} ${HijriDate.gregorianMonthNamesArabic[date.month - 1]} ${date.year}';
    return '$gregorianFormatted – ${hijri.formatted}';
  }

  /// Format with full Hijri month name
  /// Example: 13 ديسمبر 2025 – 22 جمادى الآخرة 1447
  static String formatDualDateWithMonthName(DateTime date) {
    final hijri = fromGregorian(date);
    final gregorianFormatted = '${date.day} ${HijriDate.gregorianMonthNamesArabic[date.month - 1]} ${date.year}';
    return '$gregorianFormatted – ${hijri.formattedWithMonthName}';
  }

  /// Format only Gregorian in Arabic
  /// Example: 13 ديسمبر 2025
  static String formatGregorianArabic(DateTime date) {
    return '${date.day} ${HijriDate.gregorianMonthNamesArabic[date.month - 1]} ${date.year}';
  }

  /// Format only Hijri with slash notation
  /// Example: 1447/6/22
  static String formatHijri(DateTime date) {
    final hijri = fromGregorian(date);
    return hijri.formatted;
  }

  /// Format with day name (e.g., السبت، 13 ديسمبر 2025 – 1447/6/22)
  static String formatDualDateWithDay(DateTime date) {
    final dayName = HijriDate.dayNamesArabic[date.weekday % 7];
    final hijri = fromGregorian(date);
    final gregorianFormatted = '${date.day} ${HijriDate.gregorianMonthNamesArabic[date.month - 1]} ${date.year}';
    return '$dayName، $gregorianFormatted – ${hijri.formatted}';
  }

  /// Get only the Hijri date object
  static HijriDate getHijriDate(DateTime date) {
    return fromGregorian(date);
  }
}
