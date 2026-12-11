import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'dev.dart';
import 'locale.dart';
import 'ramadan.dart';
import 'ramadan_ui.dart';
import 'services.dart';
import 'ui.dart';

part 'ramadan_features_core.dart';
part 'ramadan_features_deeds.dart';
part 'ramadan_features_duas.dart';
part 'ramadan_features_imsakiyah.dart';
part 'ramadan_features_extras.dart';

String rt(String ar, String en) => AppLocale.isEnglish ? en : ar;

class RamadanFeature {
  final IconData icon;
  final String ar, en;
  final Widget Function(RamadanSeason s, bool readOnly) page;
  final bool inArchive;
  const RamadanFeature(this.icon, this.ar, this.en, this.page, {this.inArchive = true});
  String get title => rt(ar, en);
}

final ramadanFeatures = <RamadanFeature>[
  RamadanFeature(Icons.table_chart_rounded, 'إمساكية رمضان', 'Imsakiyah', (s, r) => ImsakiyahPage(season: s), inArchive: false),
  RamadanFeature(Icons.check_circle_rounded, 'متابعة الصيام', 'Fasting tracker', (s, r) => FastingPage(season: s, readOnly: r)),
  RamadanFeature(Icons.nights_stay_rounded, 'التراويح والقيام', 'Taraweeh & Qiyam', (s, r) => NightsPage(season: s, readOnly: r)),
  RamadanFeature(Icons.menu_book_rounded, 'ختمة رمضان', 'Ramadan Khatmah', (s, r) => KhatmaPage(season: s, readOnly: r)),
  RamadanFeature(Icons.volunteer_activism_rounded, 'أعمال الخير اليومية', 'Daily good deeds', (s, r) => DeedsPage(season: s, readOnly: r)),
  RamadanFeature(Icons.auto_awesome_rounded, 'أدعية رمضان', 'Ramadan duas', (s, r) => const RamadanDuasPage()),
  RamadanFeature(Icons.calculate_rounded, 'زكاة الفطر', 'Zakat al-Fitr', (s, r) => FitrPage(season: s, readOnly: r)),
  RamadanFeature(Icons.emoji_events_rounded, 'إنجازات رمضان', 'Ramadan achievements', (s, r) => AchievementsPage(season: s, readOnly: r)),
  RamadanFeature(Icons.checklist_rounded, 'المهام اليومية', 'Daily tasks', (s, r) => DailyTasksPage(season: s, readOnly: r)),
  RamadanFeature(Icons.nightlight_round, 'العشر الأواخر', 'The last ten nights', (s, r) => LastTenPage(season: s, readOnly: r)),
  RamadanFeature(Icons.today_rounded, 'ملخص اليوم', 'Daily summary', (s, r) => DailySummaryPage(season: s, readOnly: r)),
  RamadanFeature(Icons.card_giftcard_rounded, 'بطاقات رمضانية', 'Ramadan cards', (s, r) => RamadanCardsPage(season: s, readOnly: r)),
  RamadanFeature(Icons.history_rounded, 'سجل الإنجازات', 'Achievement history', (s, r) => RamadanHistoryPage(season: s, readOnly: r)),
];

/// آخر يوم يمكن تسجيله (لا تسجيل للمستقبل).
int _lastOpenDay(RamadanSeason s, bool readOnly) {
  if (readOnly) return 0;
  if (kDevMode) return s.days;
  return s.dayOf(DateTime.now()).clamp(0, s.days).toInt();
}

/// رقم اليوم الحالي من رمضان (0 أو أقل قبل البداية).
int _todayNo(RamadanSeason s, bool readOnly) => readOnly ? -1 : s.dayOf(DateTime.now());

int _bestStreak(Set<int> done, int days) {
  var best = 0, cur = 0;
  for (var d = 1; d <= days; d++) {
    if (done.contains(d)) {
      cur++;
      best = math.max(best, cur);
    } else {
      cur = 0;
    }
  }
  return best;
}

/// سلسلة الأيام المتتالية المنتهية باليوم الحالي (أو الأمس إن لم يُسجَّل اليوم بعد).
int _currentStreak(Set<int> done, int today) {
  var d = done.contains(today) ? today : today - 1;
  var n = 0;
  while (d >= 1 && done.contains(d)) {
    n++;
    d--;
  }
  return n;
}

/// مربع إحصائية صغير.

