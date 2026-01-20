import 'package:intl/intl.dart';

class AlarmUtils {
  /// 현재 시간을 기준으로 다음 29분을 계산합니다.
  /// 예: 2:10 -> 2:29, 3:39 -> 4:29
  static DateTime calculateNext29Minute(DateTime now) {
    DateTime target = DateTime(now.year, now.month, now.day, now.hour, 29);
    
    if (target.isBefore(now) || target.isAtSameMomentAs(now)) {
      target = target.add(const Duration(hours: 1));
    }
    
    return target;
  }

  static String formatDateTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }
}
