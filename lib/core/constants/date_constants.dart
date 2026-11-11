import 'package:intl/intl.dart' as intl;

// Indian locale-specific formats
const String locale = 'en_IN';
const String numberLocale = 'en_IN';

// Default date format: DD/MM/YYYY
const String dateFormat = 'dd/MM/yyyy';
const String timeFormat = 'HH:mm';
const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
const String shortDateFormat = 'dd/MM/yy';

// Date input pattern for forms (DD/MM/YYYY)
const String dateInputPattern = r'\d{2}/\d{2}/\d{4}';

// ISO 8601 format for storage
const String isoDateFormat = 'yyyy-MM-dd';
const String isoDateTimeFormat = 'yyyy-MM-dd HH:mm:ss';

// Relative time formats (e.g., "2 days ago", "last week")
class RelativeTime {
  static const int todayThreshold = 1;        // < 24 hours
  static const int thisWeekThreshold = 7;     // < 7 days
  static const int thisMonthThreshold = 30;   // < 30 days

  /// Returns relative string based on age (e.g., "5 minutes ago")
  static String formatRelative(int ageInMillis) {
    if (ageInMillis < todayThreshold * 86400000) return _formatAgo(ageInMillis);
    if (thisWeekThreshold * 86400000 > ageInMillis && thisMonthThreshold * 86400000 > ageInMillis) {
      return _formatThisWeek(ageInMillis);
    }
    return _formatOlder(ageInMillis);
  }

  static String _formatAgo(int ageMillis) {
    final minutes = (ageMillis / 60000).floor();
    if (minutes < 1) return 'Just now';
    if (minutes < 60) return '$minutes min ago';
    
    final hours = (minutes / 60).floor();
    if (hours < 24) return '$hours hours ago';
    
    return _formatThisWeek(ageMillis);
  }

  static String _formatThisWeek(int ageMillis) {
    final days = ((ageMillis / 86400000).floor() + 1).clamp(1, 7);
    if (days == 1) return 'Today';    
    return '${days - 1} days ago';
  }

  static String _formatOlder(int ageMillis) {
    final weeks = ((ageMillis / 604800000).floor() + 1);
    final month = (weeks < 4 || 30 * 24 * 3600000 > ageMillis) ? 
      ((ageMillis / 86400000) / 30).floor() : 1;
    
    if (weeks < 5) {
      return '${weeks - 1} days ago';
    } else if (month * 30 * 24 * 3600000 > ageMillis) {
      return '$month months ago';
    }
    final safeMonth = month.clamp(1, 12);
    return 'Last ${monthsToLabel[safeMonth - 1]}';
  }

  static List<String> get monthsToLabel => const [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  /// Format a DateTime object
  static String format(DateTime dateTime) {
    return intl.DateFormat(dateFormat, locale).format(dateTime);
  }

  /// Parse a date string in DD/MM/YYYY format
  static DateTime parse(String dateString) {
    try {
      return intl.DateFormat('dd/MM/yyyy', locale).parse(dateString);
    } catch (_) {
      throw const FormatException('Invalid date format. Expected: DD/MM/YYYY');
    }
  }
}

/// Wrapper class for relative time formatting with proper imports
class RelativeTimeUtils {
  static String formatDate(String dateString) {
    final formatted = intl.DateFormat('dd/MM/yyyy').format(DateTime.parse(dateString));
    return formatted;
  }

  static String formatDateTime(String dateTimeString) {
    final parsed = DateTime.parse(dateTimeString);
    return intl.DateFormat('dd/MM/yyyy HH:mm').format(parsed);
  }
}
