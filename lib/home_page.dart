import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:hijri/hijri_calendar.dart';
import 'ramadan.dart';
import 'ramadan_page.dart';
import 'package:share_plus/share_plus.dart';
import 'services.dart';
import 'ui.dart';
import 'azkar_page.dart';
import 'hadith_page.dart';
import 'quran_page.dart';
import 'more_page.dart';
import 'daily_challenge_page.dart';
import 'qibla_page.dart';
import 'quiz_page.dart';
import 'reminders_page.dart';

class HomePage extends StatefulWidget {
  final void Function(int) onGo;
  const HomePage({super.key, required this.onGo});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<PrayerDay>? _days;
  String? _err;
  Timer? _t;
  DateTime _now = DateTime.now();
  final ValueNotifier<DateTime> _clock = ValueNotifier<DateTime>(DateTime.now());

  @override
  void initState() {
    super.initState();
    Store.prayerTick.addListener(_reload);
    _boot();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      _clock.value = now;
      if (now.year != _now.year || now.month != _now.month || now.day != _now.day) {
        if (mounted) setState(() => _now = now);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _clock.dispose();
    Store.prayerTick.removeListener(_reload);
    super.dispose();
  }

  Future<void> _boot() async {
    await _load();
    // تنبيه الصلاة مفعّل افتراضيًا، فنشرح سبب إذن الإشعارات ونطلبه مرة واحدة فقط بعد موافقة المستخدم.
    if (!mounted || !Store.nPrayer || Store.p.getBool('askedNotif') == true) return;
    if (!mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppLocale.tr('تنبيهات الصلاة')),
        content: Text(AppLocale.tr('للتنبيه عند دخول وقت كل صلاة يحتاج التطبيق إلى إذن الإشعارات.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(AppLocale.tr('لاحقًا'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(AppLocale.tr('السماح'))),
        ],
      ),
    );
    if (yes == true && mounted) {
      final granted = await askNotif(context);
      if (granted) {
        await Store.p.setBool('askedNotif', true);
        if (_days != null) Notifs.reschedule(_days!);
      } else {
        Store.nPrayer = false;
      }
    }
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _days = null);
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final d = await Prayer.days();
      if (!mounted) return;
      setState(() => _days = d);
      Notifs.reschedule(d);
    } catch (e) {
      if (mounted) setState(() => _err = errMsg(e));
    }
  }

  Future<void> _detect() async {
    final r = await Loc.detect();
    if (!mounted) return;
    if (r != null) toast(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final next = _days == null ? null : Prayer.next(_days!, _now);
    final td = Prayer.todayDate();
    PrayerDay? today;
    for (final d in _days ?? <PrayerDay>[]) {
      if (d.date == td) today = d;
    }
    final morning = _now.hour < 12;
    final mg = today?.t['Maghrib'];
    final adj = (mg != null && _now.isAfter(mg)) ? 1 : 0;
    final shifted = _now.add(Duration(days: adj));
    final note = _note(HijriCalendar.fromDate(shifted), shifted.weekday);
    final last = Store.p.getString('last');
    var challengePages = 0;
    var challengeGoal = (Store.p.getInt('dailyChallengeGoal') ?? 5).clamp(1, 100).toInt();
    var challengePrayers = 0;
    final challengeRaw = Store.p.getString(DailyChallengePage.recordKey(_now));
    if (challengeRaw != null) {
      try {
        final data = jsonDecode(challengeRaw) as Map<String, dynamic>;
        challengePages = ((data['pages'] as num?)?.toInt() ?? 0).clamp(0, 604).toInt();
        challengeGoal = ((data['goal'] as num?)?.toInt() ?? challengeGoal).clamp(1, 100).toInt();
        challengePrayers = (data['prayers'] as List? ?? []).toSet().length.clamp(0, 5).toInt();
      } catch (_) {}
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 12, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 14),
          child: Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: kGreen.withValues(alpha: .10), borderRadius: BorderRadius.circular(16)),
              child: Icon(Icons.mosque_rounded, color: kGreen, size: 25),
            ),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppLocale.tr('نور الإسلام'), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              SizedBox(height: 2),
              Text(AppLocale.tr('رفيق يومك في الطاعة والذكر'), style: TextStyle(fontSize: 12, color: Colors.grey)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .6))),
              child: Row(children: [Icon(Icons.calendar_month_rounded, size: 16, color: kGold), SizedBox(width: 5), Text('${arNum(_now.day)} ${gMonths[_now.month - 1]}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))]),
            ),
          ]),
        ),
        Panel(
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF064C3B), Color(0xFF0B7655), Color(0xFF123F35)]),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 17),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(30)), child: Row(children: [Icon(Icons.nightlight_round, color: kGold, size: 14), SizedBox(width: 6), Text(AppLocale.tr('التقويم الهجري'), style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600))])),
              const Spacer(),
              Icon(Icons.auto_awesome_rounded, color: kGold, size: 19),
            ]),
            SizedBox(height: 15),
            Text(hDate(_now, adj: adj), style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.3)),
            SizedBox(height: 4),
            Text(gDate(_now), style: const TextStyle(color: Colors.white70, fontSize: 12)),
            SizedBox(height: 12),
            Divider(color: Colors.white.withValues(alpha: .18), height: 1),
            SizedBox(height: 8),
            Row(children: [
              Icon(Icons.location_on_rounded, size: 15, color: kGold),
              SizedBox(width: 5),
              Expanded(child: Text(Loc.label, style: const TextStyle(color: Colors.white70, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
              TextButton(onPressed: _detect, style: TextButton.styleFrom(foregroundColor: kGold, visualDensity: VisualDensity.compact), child: Text(AppLocale.tr('تحديث الموقع'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
            ]),
          ]),
        ),
        Panel(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF075B46), Color(0xFF0F7A57)],
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DailyChallengePage()),
          ).then((_) { if (mounted) setState(() {}); }),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.flag_rounded, color: kGold, size: 22),
              SizedBox(width: 9),
              Expanded(child: Text(AppLocale.tr('تحدي اليوم'), style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
              Text(AppLocale.tr('ابدأ الآن'), style: TextStyle(color: Colors.white.withValues(alpha: .85), fontSize: 11)),
              Icon(Icons.chevron_left_rounded, color: Colors.white),
            ]),
            SizedBox(height: 7),
            Text(AppLocale.isEnglish
                ? 'Quran: ${arNum(challengePages)} / ${arNum(challengeGoal)} pages • Prayers: ${arNum(challengePrayers)} / 5'
                : 'القرآن: ${arNum(challengePages)} / ${arNum(challengeGoal)} صفحة  •  الصلوات: ${arNum(challengePrayers)} / ${arNum(5)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: ((challengePrayers + (challengePages / challengeGoal).clamp(0.0, 1.0)) / 6).clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                backgroundColor: Colors.white.withValues(alpha: .18),
                color: kGold,
              ),
            ),
          ]),
        ),
        if (Ramadan.isActive(Ramadan.currentOrNext(_now), _now))
          Panel(
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF063E32), Color(0xFF0B7655)]),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RamadanPage())).then((_) { if (mounted) setState(() {}); }),
            child: ValueListenableBuilder<DateTime>(
              valueListenable: _clock,
              builder: (_, now, __) {
                final season = Ramadan.currentOrNext(now);
                final day = season.dayOf(now);
                PrayerDay? todayPrayer;
                for (final d in _days ?? <PrayerDay>[]) { if (d.date == Prayer.todayDate()) todayPrayer = d; }
                final fajr = todayPrayer?.t['Fajr'];
                final maghrib = todayPrayer?.t['Maghrib'];
                DateTime? next;
                var nextIsFajr = false;
                if (fajr != null && now.isBefore(fajr)) {
                  next = fajr;
                  nextIsFajr = true;
                } else if (maghrib != null && now.isBefore(maghrib)) {
                  next = maghrib;
                } else {
                  for (final d in _days ?? <PrayerDay>[]) {
                    if (d.date.isAfter(Prayer.todayDate()) && d.t['Fajr'] != null) {
                      next = d.t['Fajr'];
                      nextIsFajr = true;
                      break;
                    }
                  }
                }
                final label = nextIsFajr
                    ? (AppLocale.isEnglish ? 'Suhoor ends at Fajr' : 'ينتهي السحور عند الفجر')
                    : (AppLocale.isEnglish ? 'Iftar at Maghrib' : 'الإفطار عند المغرب');
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.nightlight_round, color: kGold, size: 23),
                    const SizedBox(width: 9),
                    Expanded(child: Text(AppLocale.tr('رمضان مبارك'), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
                    Text(AppLocale.isEnglish ? 'Day ${arNum(day)}' : 'اليوم ${arNum(day)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                  const SizedBox(height: 8),
                  Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Expanded(child: Text(next == null ? AppLocale.tr('المواقيت غير متاحة') : hm(next), style: const TextStyle(color: kGold, fontSize: 25, fontWeight: FontWeight.w900))),
                    if (next != null) Text(dur(next.difference(now)), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_left_rounded, color: Colors.white),
                  ]),
                  const SizedBox(height: 3),
                  Text(AppLocale.tr('اضغط لفتح قسم رمضان والإمساكية'), style: const TextStyle(color: Colors.white60, fontSize: 11)),
                ]);
              },
            ),
          ),
        Panel(
          child: _days == null
              ? (_err != null
                  ? ErrorBox(msg: _err!, onRetry: _load)
                  : Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())))
              : Column(children: [
                  if (next != null) ...[
                    ValueListenableBuilder<DateTime>(
                      valueListenable: _clock,
                      builder: (_, now, __) {
                        final liveNext = Prayer.next(_days!, now) ?? next;
                        return Column(children: [
                          Text(AppLocale.isEnglish ? 'Next prayer: ${prayerNames[liveNext.key]}' : 'الصلاة القادمة: ${prayerNames[liveNext.key]}',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          Text(dur(liveNext.value.difference(now)),
                              style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: kGold)),
                          Text(AppLocale.isEnglish ? 'At ${hm(liveNext.value)}' : 'عند ${hm(liveNext.value)}'),
                        ]);
                      },
                    ),
                  ],
                  Divider(height: 22),
                  if (today == null)
                    Text(AppLocale.tr('مواقيت اليوم غير متوفرة'))
                  else
                    Row(
                      children: [
                        for (final k in prayerNames.keys)
                          Expanded(
                            child: Column(children: [
                              Text(prayerNames[k]!,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: next?.key == k ? FontWeight.bold : FontWeight.normal,
                                      color: next?.key == k ? kGold : null)),
                              SizedBox(height: 4),
                              Text(today.t[k] == null ? '—' : hm(today.t[k]!), style: const TextStyle(fontSize: 11)),
                            ]),
                          ),
                      ],
                    ),
                ]),
        ),
        Panel(
          onTap: () => openAzkar(context, 'الصباح'),
          child: Row(children: [
            Icon(morning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded, color: kGold, size: 30),
            SizedBox(width: 12),
            Expanded(
              child: Text(AppLocale.isEnglish ? (morning ? 'Morning adhkar — start your day with remembrance' : 'Evening adhkar — end your day with remembrance') : (morning ? 'أذكار الصباح — ابدأ يومك بذكر الله' : 'أذكار المساء — اختم يومك بذكر الله'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            Icon(Icons.chevron_left_rounded),
          ]),
        ),
        if (note != null)
          Panel(
            child: Row(children: [
              Icon(Icons.info_outline_rounded, color: kGold),
              SizedBox(width: 10),
              Expanded(child: Text(note)),
            ]),
          ),
        if (last != null && last.contains(':'))
          Panel(
            gradient: const LinearGradient(colors: [kGreen, Color(0xFF0F7A4F)]),
            onTap: () {
              final p = last.split(':');
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SurahPage(
                          number: int.tryParse(p[0]) ?? 1,
                          name: Store.p.getString('lastName') ?? '',
                          start: int.tryParse(p[1]) ?? 0))).then((_) => setState(() {}));
            },
            child: Row(children: [
              Icon(Icons.bookmark_rounded, color: kGold),
              SizedBox(width: 10),
              Expanded(
                  child: Text('${AppLocale.tr('متابعة القراءة')}: ${Store.p.getString('lastName') ?? ''}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              Icon(Icons.chevron_left_rounded, color: Colors.white),
            ]),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(2, 2, 2, 10),
          child: Row(children: [Text(AppLocale.tr('الوصول السريع'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), Spacer(), Text(AppLocale.tr('أقسامك الأساسية'), style: TextStyle(fontSize: 11, color: Colors.grey))]),
        ),
        Row(children: [
          _tile(AppIcons.quran, 'القرآن', () => widget.onGo(1)),
          _tile(AppIcons.tasbeeh, 'السبحة', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbeehPage()))),
          _tile(Icons.library_books_rounded, 'الأحاديث', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HadithPage()))),
          _tile(AppIcons.qibla, 'القبلة', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaPage()))),
        ]),
        Row(children: [
          _tile(Icons.quiz_rounded, 'الاختبارات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizPage()))),
          const SizedBox(width: 8),
          _tile(Icons.alarm_rounded, 'التذكيرات', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage()))),
        ]),
        SizedBox(height: 12),
        Async<Map>(
          load: () async => await Quran.ayah((dayNo() * 97 + 13) % 6236 + 1),
          builder: (c, a) {
            final s = a['surah'] as Map;
            final inS = a['numberInSurah'] as int;
            final t = Quran.clean('${a['text']}', s['number'] as int, inS);
            return Panel(
              child: Column(children: [
                Row(children: [
                  Icon(Icons.auto_stories_rounded, color: kGold),
                  SizedBox(width: 8),
                  Text(AppLocale.tr('آية اليوم'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
                SizedBox(height: 8),
                Text('$t ﴿${arNum(inS)}﴾', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, height: 2)),
                Text(AppLocale.isEnglish ? '${s['englishName']}' : '${s['name']}', style: const TextStyle(color: Colors.grey)),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  IconButton(
                    tooltip: AppLocale.tr('مشاركة'),
                    icon: Icon(Icons.share_rounded),
                    onPressed: () => Share.share('$t ﴿${arNum(inS)}﴾\n[${s['name']}]\n— تطبيق نور الإسلام'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => SurahPage(number: s['number'] as int, name: '${s['name']}', start: inS - 1))),
                    child: Text(AppLocale.tr('فتح السورة')),
                  ),
                ]),
              ]),
            );
          },
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(2, 4, 2, 10),
          child: Row(children: [
            Icon(Icons.format_quote_rounded, color: kGold),
            SizedBox(width: 8),
            Text(AppLocale.tr('من هدي النبوة'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          ]),
        ),
        const DailyHadith(compact: true),
      ],
    );
  }

  String? _note(HijriCalendar h, int wd) {
    final k = '${h.hDay}-${h.hMonth}';
    if (occasions.containsKey(k)) return AppLocale.isEnglish ? 'Today: ${AppLocale.tr(occasions[k]!)}' : 'اليوم: ${occasions[k]}';
    if (h.hMonth == 9) return AppLocale.isEnglish ? 'The blessed month of Ramadan' : 'شهر رمضان المبارك';
    if (h.hMonth != 12 && h.hDay >= 13 && h.hDay <= 15) return AppLocale.isEnglish ? 'The White Days — fasting is recommended' : 'من الأيام البيض — يُستحب صيامها';
    final daysOfTashreeq = h.hMonth == 12 && h.hDay >= 11 && h.hDay <= 13;
    if (!daysOfTashreeq && (wd == 1 || wd == 4)) return AppLocale.isEnglish ? 'Fasting on ${wd == 1 ? 'Monday' : 'Thursday'} is recommended' : 'يُستحب صيام يوم ${wd == 1 ? 'الإثنين' : 'الخميس'}';
    if (wd == 5) return AppLocale.isEnglish ? 'Friday — send abundant blessings upon the Prophet ﷺ' : 'يوم الجمعة — أكثر من الصلاة على النبي ﷺ';
    return null;
  }

  Widget _tile(IconData i, String t, VoidCallback f) => Expanded(
        child: Panel(
          onTap: f,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(children: [
            Icon(i, color: iconGreen(context)),
            SizedBox(height: 4),
            Text(AppLocale.tr(t), style: const TextStyle(fontSize: 12)),
          ]),
        ),
      );
}
