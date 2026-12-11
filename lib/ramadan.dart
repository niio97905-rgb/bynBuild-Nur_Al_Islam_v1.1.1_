import 'dart:convert';
import 'package:hijri/hijri_calendar.dart';
import 'services.dart';

/// موسم رمضان لسنة هجرية. [end] هو يوم العيد (خارج الشهر).
class RamadanSeason {
  final int year, days;
  final DateTime start;
  final bool manual;
  RamadanSeason(this.year, this.start, this.days, this.manual);
  DateTime get end => DateTime(start.year, start.month, start.day + days);

  /// رقم اليوم من رمضان (1 = أول يوم)، دون تأثر بالتوقيت الصيفي.
  int dayOf(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays + 1;
  DateTime date(int day) => DateTime(start.year, start.month, start.day + day - 1);
}

class Ramadan {
  /// الحساب الفلكي (أم القرى) دون تعديل المستخدم.
  static RamadanSeason computed(int year) {
    final h = HijriCalendar();
    final g = h.hijriToGregorian(year, 9, 1);
    return RamadanSeason(year, DateTime(g.year, g.month, g.day), h.getDaysInMonth(year, 9), false);
  }

  static RamadanSeason season(int year) {
    final auto = computed(year);
    final start = DateTime.tryParse(Store.p.getString('ramStart_$year') ?? '');
    final days = Store.p.getInt('ramDays_$year');
    return RamadanSeason(year, start ?? auto.start, days ?? auto.days, start != null || days != null);
  }

  static Future<void> save(int year, DateTime start, int days) async {
    await Store.p.setString('ramStart_$year', start.toIso8601String().substring(0, 10));
    await Store.p.setInt('ramDays_$year', days);
  }

  static Future<void> reset(int year) async {
    await Store.p.remove('ramStart_$year');
    await Store.p.remove('ramDays_$year');
  }

  /// الموسم الجاري إن وُجد، وإلا أقرب موسم قادم.
  static RamadanSeason currentOrNext(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final y = HijriCalendar.fromDate(now).hYear;
    for (var i = y - 1; i <= y + 1; i++) {
      final s = season(i);
      if (today.isBefore(s.end)) return s;
    }
    return season(y + 2);
  }

  static bool isActive(RamadanSeason s, DateTime now) => !now.isBefore(s.start) && now.isBefore(s.end);

  /// السنوات المنتهية التي سجّل فيها المستخدم بيانات.
  static List<int> archive(DateTime now) {
    final years = <int>[];
    for (final k in Store.p.getKeys()) {
      final m = RegExp(r'^ram_(\d{4})$').firstMatch(k);
      if (m == null) continue;
      final y = int.parse(m[1]!);
      if (!now.isBefore(season(y).end)) years.add(y);
    }
    return years..sort((a, b) => b.compareTo(a));
  }
}

/// بيانات المستخدم لكل رمضان (محفوظة على الجهاز).
class RamadanData {
  final int year;
  final Map<String, dynamic> _m;
  RamadanData(this.year) : _m = _read(year);

  static Map<String, dynamic> _read(int year) {
    try {
      return Map<String, dynamic>.from(jsonDecode(Store.p.getString('ram_$year') ?? '{}') as Map);
    } catch (_) {
      return {};
    }
  }

  Set<int> values(String key) {
    final raw = _m[key];
    if (raw is! List) return <int>{};
    return {for (final value in raw) if (value is num) value.toInt()};
  }

  Future<void> toggle(String key, int value) async {
    final s = values(key);
    if (!s.remove(value)) s.add(value);
    _m[key] = s.toList();
    await Store.p.setString('ram_$year', jsonEncode(_m));
  }

  /// يضبط وجود قيمة في مجموعة دون عكسها (يحفظ البيانات القديمة كما هي).
  Future<void> setIn(String key, int value, bool on) async {
    final s = values(key);
    if (on) {
      s.add(value);
    } else {
      s.remove(value);
    }
    _m[key] = s.toList();
    await Store.p.setString('ram_$year', jsonEncode(_m));
  }

  double number(String key) {
    final value = _m[key];
    return value is num ? value.toDouble() : 0;
  }

  Future<void> setNumber(String key, num value) async {
    _m[key] = value;
    await Store.p.setString('ram_$year', jsonEncode(_m));
  }
}
