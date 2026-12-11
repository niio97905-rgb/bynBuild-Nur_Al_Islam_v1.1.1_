import 'locale.dart';
import 'services.dart';

/// إعدادات التذكيرات (تُحفظ محليًا). الأوقات بالدقائق من منتصف الليل.
class Reminders {
  static bool prayer(String k) => Store.p.getBool('np_$k') ?? true;
  static Future<void> setPrayer(String k, bool v) => Store.p.setBool('np_$k', v);

  /// عدد دقائق التنبيه قبل الأذان.
  static int get offset => Store.p.getInt('prayerOffset') ?? 0;
  static set offset(int v) => Store.p.setInt('prayerOffset', v);

  static bool on(String id) =>
      Store.p.getBool('rem_$id') ?? ((id == 'morning' || id == 'evening') && Store.nAzkar);
  static Future<void> setOn(String id, bool v) => Store.p.setBool('rem_$id', v);

  /// null للأذكار = تلقائي حسب الصلاة.
  static int? time(String id) =>
      Store.p.getInt('remT_$id') ?? const {'quran': 20 * 60, 'wird': 21 * 60, 'tasks': 20 * 60}[id];
  static Future<void> setTime(String id, int? minutes) async {
    if (minutes == null) {
      await Store.p.remove('remT_$id');
    } else {
      await Store.p.setInt('remT_$id', minutes);
    }
  }

  static const ids = ['morning', 'evening', 'quran', 'wird', 'tasks'];

  /// تذكيرات رمضان، مع أوقات افتراضية مرتبطة بالإمساكية أو وقت يحدده المستخدم.
  static bool get ramadanSuhoor => Store.p.getBool('rem_ram_suhoor') ?? false;
  static bool get ramadanIftar => Store.p.getBool('rem_ram_iftar') ?? false;
  static int? get ramadanSuhoorTime => Store.p.getInt('remT_ram_suhoor');
  static int? get ramadanIftarTime => Store.p.getInt('remT_ram_iftar');
  static Future<void> setRamadanSuhoor(bool v) => Store.p.setBool('rem_ram_suhoor', v);
  static Future<void> setRamadanIftar(bool v) => Store.p.setBool('rem_ram_iftar', v);
  static Future<void> setRamadanSuhoorTime(int? minutes) async {
    if (minutes == null) { await Store.p.remove('remT_ram_suhoor'); }
    else { await Store.p.setInt('remT_ram_suhoor', minutes); }
  }
  static Future<void> setRamadanIftarTime(int? minutes) async {
    if (minutes == null) { await Store.p.remove('remT_ram_iftar'); }
    else { await Store.p.setInt('remT_ram_iftar', minutes); }
  }

  static String title(String id) {
    final en = AppLocale.isEnglish;
    switch (id) {
      case 'morning':
        return en ? 'Morning Adhkar' : 'أذكار الصباح';
      case 'evening':
        return en ? 'Evening Adhkar' : 'أذكار المساء';
      case 'quran':
        return en ? 'Quran reading' : 'قراءة القرآن';
      case 'tasks':
        return en ? 'Daily Ramadan tasks' : 'مهام رمضان اليومية';
      default:
        return en ? 'Daily wird' : 'الورد اليومي';
    }
  }

  static String body(String id) {
    final en = AppLocale.isEnglish;
    switch (id) {
      case 'morning':
        return en ? 'Keep up your morning adhkar' : 'حافظ على أذكار الصباح';
      case 'evening':
        return en ? 'Keep up your evening adhkar' : 'حافظ على أذكار المساء';
      case 'quran':
        return en ? 'Take a few minutes to read the Quran' : 'خصّص دقائق لقراءة القرآن الكريم';
      case 'tasks':
        return en ? 'Review and complete your daily Ramadan tasks' : 'راجع مهامك الرمضانية اليومية وأكمل ما تستطيع منها';
      default:
        return en ? 'Complete your daily goal and log your progress' : 'أكمل وردك اليومي وسجّل إنجازك في تحدي اليوم';
    }
  }
}
