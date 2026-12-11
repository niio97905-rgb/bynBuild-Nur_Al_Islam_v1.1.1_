import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'services.dart';
import 'ui.dart';
import 'azkar_page.dart';
import 'hadith_page.dart';
import 'names_page.dart';
import 'quiz_page.dart';
import 'reminders_page.dart';
import 'ramadan_page.dart';
import 'tools_pages.dart';
import 'progress_tools_page.dart';

const prophets = [
  ['آدم', 'النبي آدم عليه السلام'],
  ['إدريس', 'النبي إدريس عليه السلام'],
  ['نوح', 'النبي نوح عليه السلام'],
  ['هود', 'النبي هود عليه السلام'],
  ['صالح', 'النبي صالح عليه السلام'],
  ['إبراهيم', 'النبي إبراهيم عليه السلام'],
  ['لوط', 'النبي لوط عليه السلام'],
  ['إسماعيل', 'النبي إسماعيل عليه السلام'],
  ['إسحاق', 'النبي إسحاق عليه السلام'],
  ['يعقوب', 'النبي يعقوب عليه السلام'],
  ['يوسف', 'النبي يوسف عليه السلام'],
  ['أيوب', 'النبي أيوب عليه السلام'],
  ['شعيب', 'النبي شعيب عليه السلام'],
  ['موسى', 'النبي موسى عليه السلام'],
  ['هارون', 'النبي هارون عليه السلام'],
  ['ذو الكفل', 'النبي ذو الكفل'],
  ['داود', 'النبي داود عليه السلام'],
  ['سليمان', 'النبي سليمان عليه السلام'],
  ['إلياس', 'النبي إلياس عليه السلام'],
  ['اليسع', 'النبي اليسع عليه السلام'],
  ['يونس', 'النبي يونس عليه السلام'],
  ['زكريا', 'النبي زكريا عليه السلام'],
  ['يحيى', 'النبي يحيى بن زكريا'],
  ['عيسى', 'النبي عيسى عليه السلام'],
];

const seerah = [
  ['مولد النبي ﷺ ونشأته', 'مولد النبي محمد'],
  ['بدء الوحي', 'بدء الوحي النبي محمد غار حراء'],
  ['الإسراء والمعراج', 'الإسراء والمعراج'],
  ['بيعة العقبة', 'بيعة العقبة'],
  ['الهجرة النبوية', 'الهجرة النبوية'],
  ['غزوة بدر', 'غزوة بدر'],
  ['غزوة أحد', 'غزوة أحد'],
  ['غزوة الخندق', 'غزوة الخندق'],
  ['صلح الحديبية', 'صلح الحديبية'],
  ['فتح مكة', 'فتح مكة'],
  ['حجة الوداع', 'حجة الوداع'],
  ['وفاة النبي ﷺ', 'وفاة النبي محمد'],
];

const occasions = {
  '1-1': 'رأس السنة الهجرية',
  '10-1': 'يوم عاشوراء',
  '12-3': 'المولد النبوي (على المشهور)',
  '1-9': 'بداية شهر رمضان (بحسب الحساب الفلكي)',
  '1-10': 'عيد الفطر',
  '9-12': 'يوم عرفة',
  '10-12': 'عيد الأضحى',
};

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  void _go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, String t, Widget w) => Panel(
          padding: EdgeInsets.zero,
          onTap: () => _go(context, w),
          child: ListTile(leading: Icon(i, color: iconGreen(context)), title: Text(AppLocale.tr(t)), trailing: Icon(Icons.chevron_left_rounded)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('المزيد'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kGreen, Color(0xFF0D7957)]),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .13), borderRadius: BorderRadius.circular(16)),
              child: Icon(Icons.grid_view_rounded, color: kGold, size: 26),
            ),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppLocale.tr('محتوى إضافي'), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              SizedBox(height: 3),
              Text(AppLocale.tr('أدوات ومراجع تساعدك في يومك'), style: TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
          ]),
        ),
        item(Icons.nightlight_round, 'قسم رمضان', const RamadanPage()),
        item(Icons.backup_rounded, 'النسخ الاحتياطي والاستعادة', const ProgressBackupPage()),
        item(Icons.ios_share_rounded, 'مشاركة الإنجاز كصورة', const ProgressSharePage()),
        item(Icons.library_books_rounded, 'الحديث النبوي', const HadithPage()),
        item(Icons.quiz_rounded, 'الاختبارات الإسلامية', const QuizPage()),
        item(Icons.alarm_rounded, 'التذكيرات الذكية', const RemindersPage()),
        item(Icons.exposure_rounded, AppLocale.isEnglish ? 'Qada Counter' : 'عدّاد القضاء', const QadaPage()),
        item(AppIcons.tasbeeh, 'السبحة الإلكترونية', const TasbeehPage()),
        item(Icons.auto_awesome_rounded, 'أسماء الله الحسنى', const NamesPage()),
        item(Icons.calendar_month_rounded, 'التقويم الهجري والمناسبات', const CalendarPage()),
        item(Icons.groups_rounded, 'قصص الأنبياء', StoriesPage(title: AppLocale.tr('قصص الأنبياء'), items: prophets)),
        item(Icons.history_edu_rounded, 'السيرة النبوية', StoriesPage(title: AppLocale.tr('السيرة النبوية'), items: seerah)),
        item(Icons.favorite_rounded, 'المفضلة', Scaffold(appBar: _FavBar(), body: FavsTab())),
        item(Icons.settings_rounded, 'الإعدادات', const SettingsPage()),
        Padding(
          padding: EdgeInsets.all(10),
          child: Text(
            AppLocale.isEnglish
                ? 'Sources: Quran text, commentary, translations and recitations: alquran.cloud • Adhkar: Hisn al-Muslim • Hadith: open hadith-api repository • Prayer times: Aladhan API • Prophetic stories and biography: Wikipedia.'
                : 'المصادر: القرآن والتفسير الميسّر والترجمة والتلاوات: alquran.cloud • الأذكار: حصن المسلم (hisnmuslim.com) • الأحاديث: مستودع hadith-api المفتوح • المواقيت: Aladhan API • قصص الأنبياء والسيرة: ويكيبيديا العربية (للاستزادة راجع كتب القصص والسيرة المعتمدة).',
            style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.6),
          ),
        ),
      ]),
    );
  }
}

class _FavBar extends StatelessWidget implements PreferredSizeWidget {
  const _FavBar();
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) => AppBar(title: Text(AppLocale.tr('المفضلة')));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _downloading = false;
  int _taps = 0;


  Future<void> _dl() async {
    if (_downloading) return;
    setState(() => _downloading = true);
    final prog = ValueNotifier<int>(0);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: ValueListenableBuilder<int>(
          valueListenable: prog,
          builder: (_, v, __) => AlertDialog(
            title: Text(AppLocale.tr('تحميل المصحف للقراءة دون إنترنت')),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              LinearProgressIndicator(value: v / 114),
              SizedBox(height: 12),
              Text(AppLocale.isEnglish ? '${arNum(v)} / 114 surahs' : '${arNum(v)} / ${arNum(114)} سورة'),
              SizedBox(height: 4),
              Text(AppLocale.tr('اترك التطبيق مفتوحًا حتى يكتمل التحميل'), style: TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
        ),
      ),
    );
    String? err;
    try {
      await Quran.downloadAll((i) => prog.value = i);
    } catch (e) {
      err = errMsg(e);
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() => _downloading = false);
      }
      prog.dispose();
    }
    if (mounted) toast(context, err ?? (AppLocale.isEnglish ? 'The full Quran has been downloaded' : 'تم تحميل المصحف كاملًا مع التفسير والترجمة'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('الإعدادات'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: Icon(Icons.language_rounded),
              title: Text(AppLocale.tr('اللغة')),
              subtitle: Text(AppLocale.isEnglish ? 'English' : 'العربية'),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final selected = await showDialog<String>(
                  context: context,
                  builder: (c) => SimpleDialog(
                    title: Text(AppLocale.tr('اختر لغة التطبيق')),
                    children: [
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, 'ar'),
                        child: Row(children: [
                          Icon(Icons.language_rounded),
                          SizedBox(width: 12),
                          Text(AppLocale.tr('العربية')),
                          const Spacer(),
                          if (!AppLocale.isEnglish) Icon(Icons.check_rounded, color: kGreen),
                        ]),
                      ),
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, 'en'),
                        child: Row(children: [
                          Icon(Icons.language_rounded),
                          SizedBox(width: 12),
                          Text('English'),
                          const Spacer(),
                          if (AppLocale.isEnglish) Icon(Icons.check_rounded, color: kGreen),
                        ]),
                      ),
                    ],
                  ),
                );
                if (selected != null) {
                  await AppLocale.setLanguage(selected);
                  WidgetsBinding.instance.addPostFrameCallback((_) => rebuildApp());
                }
              },
            ),
            Divider(height: 1),
            SwitchListTile(
              title: Text(AppLocale.tr('الوضع الليلي')),
              value: Store.dark.value,
              onChanged: (v) {
                Store.dark.value = v;
                Store.p.setBool('dark', v);
                setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_calendar_rounded),
              title: Text(AppLocale.isEnglish ? 'Ramadan dates' : 'تاريخ رمضان'),
              subtitle: Text(AppLocale.isEnglish ? 'Adjust to your local moon sighting' : 'ضبط يدوي حسب رؤية الهلال في بلدك'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RamadanDatePage())),
            ),
            ListTile(
              leading: const Icon(Icons.alarm_rounded),
              title: Text(AppLocale.isEnglish ? 'Smart reminders' : 'التذكيرات الذكية'),
              subtitle: Text(AppLocale.isEnglish ? 'Prayer, adhkar, Quran and daily wird' : 'الصلاة والأذكار والقرآن والورد اليومي'),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage())),
            ),
            ListTile(
              leading: Icon(AppIcons.notifications),
              title: Text(AppLocale.tr('إرسال إشعار تجريبي')),
              onTap: () async {
                final r = await Notifs.test();
                if (mounted) toast(context, r);
              },
            ),
            ListTile(
              leading: Icon(AppIcons.settings),
              title: Text(AppLocale.tr('إعدادات التطبيق والأذونات')),
              subtitle: Text(AppLocale.tr('إدارة أذونات التطبيق والإشعارات من إعدادات الجهاز')),
              onTap: () => Geolocator.openAppSettings(),
            ),
            ListTile(
              leading: Icon(Icons.my_location_rounded),
              title: Text(AppLocale.tr('إعدادات خدمة الموقع')),
              subtitle: Text(AppLocale.tr('تشغيل أو إيقاف خدمة تحديد الموقع في الجهاز')),
              onTap: () => Geolocator.openLocationSettings(),
            ),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppLocale.tr('شكل الأرقام'), style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(AppLocale.tr('عربية ١٢٣'))),
                  ButtonSegment(value: true, label: Text(AppLocale.tr('إنجليزية 123'))),
                ],
                selected: {Store.western},
                onSelectionChanged: (s) {
                  Store.western = s.first;
                  rebuildApp();
                  setState(() {});
                },
              ),
            ),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppLocale.tr('طريقة حساب المواقيت'), style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<int>(
              isExpanded: true,
              value: !Store.methodManual ? -1 : (methods.containsKey(Store.method) ? Store.method : 3),
              items: [for (final e in methodsWithAuto.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) async {
                if (v == null) return;
                if (v == -1) { await Store.useAutoMethod(Loc.countryCode); if (mounted) setState(() {}); return; }
                setState(() => Store.method = v);
              },
            ),
            SizedBox(height: 10),
            Text(AppLocale.tr('القارئ الافتراضي'), style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              isExpanded: true,
              value: reciters.containsKey(Store.reciter) ? Store.reciter : 'ar.alafasy',
              items: [for (final e in reciters.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) {
                if (v != null) setState(() => Store.reciter = v);
              },
            ),
          ]),
        ),
        Panel(
          child: ValueListenableBuilder<double>(
            valueListenable: Store.fontSize,
            builder: (_, v, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(AppLocale.isEnglish ? 'Quran font size: ${arNum(v.round())}' : 'حجم خط المصحف: ${arNum(v.round())}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                min: 18,
                max: 44,
                value: v,
                onChanged: (x) => Store.fontSize.value = x,
                onChangeEnd: (x) => Store.p.setDouble('fs', x),
              ),
            ]),
          ),
        ),
        Panel(
          onTap: _dl,
          child: Row(children: [
            Icon(Icons.download_for_offline_rounded, color: iconGreen(context)),
            SizedBox(width: 12),
            Expanded(child: Text(AppLocale.tr('تحميل المصحف كاملًا (مع التفسير والترجمة) للقراءة دون إنترنت'))),
          ]),
        ),
        Panel(
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              Icon(Icons.info_outline_rounded, color: kGold),
              SizedBox(height: 6),
              Text(AppLocale.tr('نور الإسلام'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  _taps++;
                  if (_taps < 7) return;
                  _taps = 0;
                  final on = !(Store.p.getBool('devMode') ?? false);
                  await Store.p.setBool('devMode', on);
                  if (mounted) toast(context, on ? 'وضع المطور: مفعّل — كل الأقسام مفتوحة' : 'وضع المطور: متوقف');
                },
                child: Padding(padding: const EdgeInsets.all(6), child: Text(AppLocale.tr('الإصدار 1.1.0'))),
              ),
              SizedBox(height: 4),
              Text(AppLocale.tr('تم صنع التطبيق من أمـيــن صـــــبــري'), style: TextStyle(color: kGold, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(8),
          child: Text(AppLocale.tr('التلاوات الصوتية تحتاج اتصالًا بالإنترنت. باقي المحتوى يُحفظ تلقائيًا بعد أول فتح له.'),
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ),
      ]),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late final HijriCalendar _today = HijriCalendar.now();
  late int _y = _today.hYear;
  late int _m = _today.hMonth;

  void _go(int d) => setState(() {
        _m += d;
        if (_m > 12) {
          _m = 1;
          _y++;
        }
        if (_m < 1) {
          _m = 12;
          _y--;
        }
      });

  @override
  Widget build(BuildContext context) {
    final hc = HijriCalendar();
    final first = hc.hijriToGregorian(_y, _m, 1);
    final len = hc.getDaysInMonth(_y, _m);
    final off = (first.weekday + 1) % 7;
    final heads = AppLocale.isEnglish ? ['Sa','Su','Mo','Tu','We','Th','Fr'] : ['س','ح','ن','ث','ر','خ','ج'];
    final cells = <Widget>[
      for (final h in heads) Center(child: Text(h, style: const TextStyle(fontWeight: FontWeight.bold, color: kGold))),
      for (var i = 0; i < off; i++) const SizedBox.shrink(),
      for (var d = 1; d <= len; d++)
        Builder(builder: (context) {
          final g = DateTime(first.year, first.month, first.day + d - 1);
          final isToday = _y == _today.hYear && _m == _today.hMonth && d == _today.hDay;
          final occ = occasions.containsKey('$d-$_m');
          return Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isToday ? kGreen : (occ ? kGold.withValues(alpha: .25) : null),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(arNum(d), style: TextStyle(fontWeight: FontWeight.bold, color: isToday ? Colors.white : null)),
              Text(arNum(g.day), style: TextStyle(fontSize: 9, color: isToday ? Colors.white70 : Colors.grey)),
            ]),
          );
        }),
    ];
    final occs = [
      for (final e in occasions.entries)
        if (e.key.endsWith('-$_m')) e,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('التقويم الهجري'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Row(children: [
          IconButton(onPressed: () => _go(-1), icon: Icon(Icons.chevron_right_rounded)),
          Expanded(
            child: Text(AppLocale.isEnglish ? '${hMonths[_m - 1]} ${arNum(_y)} AH' : '${hMonths[_m - 1]} ${arNum(_y)} هـ',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          IconButton(onPressed: () => _go(1), icon: Icon(Icons.chevron_left_rounded)),
        ]),
        Text(AppLocale.isEnglish ? 'Corresponds to ${gMonths[first.month - 1]} ${arNum(first.year)} CE and later' : 'يوافق ${gMonths[first.month - 1]} ${arNum(first.year)} م وما بعده',
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: .85,
          children: cells,
        ),
        SizedBox(height: 8),
        for (final e in occs)
          Panel(
            child: Row(children: [
              Icon(Icons.star_rounded, color: kGold),
              SizedBox(width: 10),
              Expanded(child: Text(AppLocale.isEnglish ? '${arNum(e.key.split('-')[0])} ${hMonths[_m - 1]} — ${AppLocale.tr(e.value)}' : '${arNum(e.key.split('-')[0])} ${hMonths[_m - 1]} — ${e.value}')),
            ]),
          ),
        Text(AppLocale.tr('التواريخ بحسب تقويم أم القرى، وقد تختلف يومًا بحسب الرؤية المحلية للهلال.'),
            style: TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }
}

class StoriesPage extends StatelessWidget {
  final String title;
  final List<List<String>> items;
  const StoriesPage({super.key, required this.title, required this.items});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: items.length,
        itemBuilder: (c, i) => ListTile(
          leading: CircleAvatar(backgroundColor: kGreen, foregroundColor: Colors.white, child: Text(arNum(i + 1), style: const TextStyle(fontSize: 12))),
          title: Text(AppLocale.tr(items[i][0])),
          trailing: Icon(Icons.chevron_left_rounded),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => WikiPage(title: AppLocale.tr(items[i][0]), query: items[i][1]))),
        ),
      ),
    );
  }
}

class WikiPage extends StatelessWidget {
  final String title, query;
  const WikiPage({super.key, required this.title, required this.query});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Async<Map<String, String>>(
        load: () => Wiki.fetch(query),
        builder: (c, r) {
          var t = r['text'] ?? '';
          if (t.length > 7000) t = '${t.substring(0, 7000)}…';
          t = t.replaceAll(RegExp(r'\n{3,}'), '\n\n');
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(r['title'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kGold)),
            SizedBox(height: 10),
            Text(t.isEmpty ? AppLocale.tr('لا يوجد نص متاح.') : t, style: const TextStyle(fontSize: 17, height: 1.9)),
            SizedBox(height: 16),
            Text(
              AppLocale.isEnglish ? 'Source: Wikipedia. Please verify with authentic references and scholars.' : 'المصدر: ويكيبيديا العربية. للتحقق والاستزادة راجع كتب القصص والسيرة المعتمدة وأهل العلم.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ]);
        },
      ),
    );
  }
}
