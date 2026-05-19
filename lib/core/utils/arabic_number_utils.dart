/// Arabic Number Utility - تحويل الأرقام إلى العربية
/// Converts Western digits (0-9) to Arabic-Indic digits (٠-٩)

class ArabicNumberUtils {
  ArabicNumberUtils._();

  /// Arabic-Indic digits mapping
  static const Map<String, String> _arabicDigits = {
    '0': '٠',
    '1': '١',
    '2': '٢',
    '3': '٣',
    '4': '٤',
    '5': '٥',
    '6': '٦',
    '7': '٧',
    '8': '٨',
    '9': '٩',
  };

  /// Convert a number or string containing numbers to Arabic numerals
  /// Example: "123" → "١٢٣", 456 → "٤٥٦"
  static String toArabic(dynamic value) {
    final str = value.toString();
    return str.split('').map((char) => _arabicDigits[char] ?? char).join();
  }

  /// Convert Arabic numerals back to Western numerals
  /// Example: "١٢٣" → "123"
  static String toWestern(String arabicNumber) {
    final reverseMap = _arabicDigits.map((k, v) => MapEntry(v, k));
    return arabicNumber.split('').map((char) => reverseMap[char] ?? char).join();
  }

  /// Format a number with Arabic numerals and optional suffix
  /// Example: formatWithSuffix(5, 'دقيقة') → "٥ دقيقة"
  static String formatWithSuffix(dynamic number, String suffix) {
    return '${toArabic(number)} $suffix';
  }

  /// Format percentage with Arabic numerals
  /// Example: formatPercent(75.5) → "٧٥.٥%"
  static String formatPercent(double value, {int decimals = 0}) {
    return '${toArabic(value.toStringAsFixed(decimals))}%';
  }

  /// Format time (minutes:seconds or hours:minutes) with Arabic numerals
  /// Example: formatTime(125) → "٢:٠٥" (2 minutes 5 seconds)
  static String formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${toArabic(minutes)}:${toArabic(seconds.toString().padLeft(2, '0'))}';
  }

  /// Format duration in minutes with Arabic numerals
  /// Example: formatDuration(90) → "٩٠ دقيقة"
  static String formatDuration(int minutes) {
    return formatWithSuffix(minutes, 'دقيقة');
  }

  /// Format count with Arabic numerals and singular/plural suffix
  /// Example: formatCount(3, 'سؤال', 'أسئلة') → "٣ أسئلة"
  static String formatCount(int count, String singular, String plural) {
    final suffix = count == 1 ? singular : plural;
    return '${toArabic(count)} $suffix';
  }
}

/// Extension on int for easy Arabic number conversion
extension ArabicIntExtension on int {
  String get arabic => ArabicNumberUtils.toArabic(this);
  String arabicWith(String suffix) => ArabicNumberUtils.formatWithSuffix(this, suffix);
}

/// Extension on double for easy Arabic number conversion
extension ArabicDoubleExtension on double {
  String get arabic => ArabicNumberUtils.toArabic(this);
  String arabicPercent({int decimals = 0}) => ArabicNumberUtils.formatPercent(this, decimals: decimals);
}

/// Extension on String for easy Arabic number conversion
extension ArabicStringExtension on String {
  String get toArabicNumbers => ArabicNumberUtils.toArabic(this);
}
