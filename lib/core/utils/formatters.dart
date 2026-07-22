import 'package:intl/intl.dart';

/// Utility class for formatting dates, currency, and numbers
class AppFormatters {
  static final DateFormat _dateFormatter = DateFormat('MMM dd, yyyy');
  static final DateFormat _shortDateFormatter = DateFormat('MM/dd/yy');
  static final DateFormat _dateTimeFormatter = DateFormat('MMM dd, yyyy hh:mm a');
  static final NumberFormat _currencyFormatter = NumberFormat.currency(symbol: r'$', decimalDigits: 2);
  static final NumberFormat _compactNumberFormatter = NumberFormat.compact();

  /// Format DateTime to readable string (e.g., "Jan 15, 2024")
  static String formatDate(DateTime date) {
    return _dateFormatter.format(date);
  }

  /// Format DateTime to short string (e.g., "01/15/24")
  static String formatShortDate(DateTime date) {
    return _shortDateFormatter.format(date);
  }

  /// Format DateTime with time (e.g., "Jan 15, 2024 10:30 AM")
  static String formatDateTime(DateTime date) {
    return _dateTimeFormatter.format(date);
  }

  /// Format double as currency (e.g., "$12.34")
  static String formatCurrency(double amount, {String? symbol}) {
    if (symbol != null) {
      final formatter = NumberFormat.currency(symbol: symbol, decimalDigits: 2);
      return formatter.format(amount);
    }
    return _currencyFormatter.format(amount);
  }

  /// Format large numbers compactly (e.g., 1200 -> "1.2K")
  static String formatCompactNumber(num number) {
    return _compactNumberFormatter.format(number);
  }

  /// Parse string to DateTime (handles multiple formats)
  static DateTime? parseDate(String dateString) {
    final formats = [
      'MM/dd/yyyy',
      'dd/MM/yyyy',
      'yyyy-MM-dd',
      'MMM dd, yyyy',
      'dd MMM yyyy',
      'MM/dd/yy',
    ];

    for (final format in formats) {
      try {
        return DateFormat(format).parse(dateString);
      } catch (e) {
        // Try next format
      }
    }
    return null;
  }

  /// Calculate relative time string (e.g., "2 hours ago", "3 days ago")
  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} year${(difference.inDays / 365).floor() == 1 ? '' : 's'} ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} month${(difference.inDays / 30).floor() == 1 ? '' : 's'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }
}
