import 'dart:convert';

import 'package:flutter/material.dart';
import 'locale.dart';
import 'services.dart';
import 'ui.dart';

class DailyChallengePage extends StatefulWidget {
  const DailyChallengePage({super.key});

  static String recordKey(DateTime date) =>
      'dailyChallenge_${date.year.toString().padLeft(4, '0')}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

  @override
  State<DailyChallengePage> createState() => _DailyChallengePageState();
}

class _DailyChallengePageState extends State<DailyChallengePage> {
  static const _prayers = <({String id, String name, String hint, IconData icon})>[
    (id: 'fajr', name: 'الفجر', hint: 'صلاة الفجر', icon: Icons.wb_twilight_rounded),
    (id: 'dhuhr', name: 'الظهر', hint: 'صلاة الظهر', icon: Icons.wb_sunny_outlined),
    (id: 'asr', name: 'العصر', hint: 'صلاة العصر', icon: Icons.wb_sunny_rounded),
    (id: 'maghrib', name: 'المغرب', hint: 'صلاة المغرب', icon: Icons.wb_twilight),
    (id: 'isha', name: 'العشاء', hint: 'صلاة العشاء', icon: Icons.nights_stay_outlined),
  ];

  late String _key;
  int _pages = 0;
  int _goal = 5;
  Set<String> _done = {};

  @override
  void initState() {
    super.initState();
    _key = DailyChallengePage.recordKey(DateTime.now());
    _goal = (Store.p.getInt('dailyChallengeGoal') ?? 5).clamp(1, 100).toInt();
    final raw = Store.p.getString(_key);
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _pages = (data['pages'] as num?)?.toInt().clamp(0, 604).toInt() ?? 0;
        _done = (data['prayers'] as List? ?? [])
            .map((e) => '$e')
            .where((e) => _prayers.any((p) => p.id == e))
            .toSet();
        _goal = ((data['goal'] as num?)?.toInt() ?? _goal).clamp(1, 100).toInt();
      } catch (_) {
        _pages = 0;
        _done = {};
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _ensureToday() async {
    final todayKey = DailyChallengePage.recordKey(DateTime.now());
    if (todayKey == _key) return;
    _key = todayKey;
    _pages = 0;
    _done = {};
    _goal = (Store.p.getInt('dailyChallengeGoal') ?? 5).clamp(1, 100).toInt();
    final raw = Store.p.getString(_key);
    if (raw != null) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _pages = (data['pages'] as num?)?.toInt().clamp(0, 604).toInt() ?? 0;
        _done = (data['prayers'] as List? ?? [])
            .map((e) => '$e')
            .where((e) => _prayers.any((p) => p.id == e))
            .toSet();
        _goal = ((data['goal'] as num?)?.toInt() ?? _goal).clamp(1, 100).toInt();
      } catch (_) {
        _pages = 0;
        _done = {};
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    await Store.p.setInt('dailyChallengeGoal', _goal);
    await Store.p.setString(_key, jsonEncode({
      'pages': _pages,
      'goal': _goal,
      'prayers': _done.toList(),
      'updatedAt': DateTime.now().toIso8601String(),
    }));
  }

  Future<void> _changePages(int delta) async {
    await _ensureToday();
    if (!mounted) return;
    final next = (_pages + delta).clamp(0, 604).toInt();
    if (next == _pages) return;
    setState(() => _pages = next);
    await _save();
  }

  Future<void> _togglePrayer(String id, bool checked) async {
    await _ensureToday();
    if (!mounted) return;
    setState(() {
      if (checked) {
        _done.add(id);
      } else {
        _done.remove(id);
      }
    });
    await _save();
  }

  Future<void> _editGoal() async {
    await _ensureToday();
    if (!mounted) return;
    final controller = TextEditingController(text: '$_goal');
    String? error;
    final value = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(AppLocale.tr('هدف القراءة اليومي')),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textDirection: AppLocale.isEnglish ? TextDirection.ltr : TextDirection.rtl,
            decoration: InputDecoration(
              labelText: AppLocale.tr('عدد الصفحات'),
              helperText: AppLocale.isEnglish ? 'Choose a goal from 1 to 100 pages' : 'اختر هدفًا من ${arNum(1)} إلى ${arNum(100)} صفحة',
              errorText: error == null ? null : (AppLocale.isEnglish ? 'Enter a number from 1 to 100' : error),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(AppLocale.tr('إلغاء'))),
            FilledButton(
              onPressed: () {
                final normalized = controller.text.trim().replaceAllMapped(
                  RegExp(r'[٠-٩]'),
                  (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}',
                );
                final n = int.tryParse(normalized);
                if (n != null && n >= 1 && n <= 100) {
                  Navigator.pop(c, n);
                } else {
                  setD(() => error = 'أدخل رقمًا من ${arNum(1)} إلى ${arNum(100)}');
                }
              },
              child: Text(AppLocale.tr('حفظ')),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (value == null || !mounted) return;
    setState(() => _goal = value);
    await _save();
  }

  bool _recordComplete(String key) {
    final raw = Store.p.getString(key);
    if (raw == null) return false;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final pages = (m['pages'] as num?)?.toInt() ?? 0;
      final goal = (m['goal'] as num?)?.toInt() ?? 5;
      final prayers = (m['prayers'] as List? ?? []).toSet();
      return pages >= goal && _prayers.every((p) => prayers.contains(p.id));
    } catch (_) {
      return false;
    }
  }

  int _streak() {
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    if (!_recordComplete(DailyChallengePage.recordKey(day))) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    var count = 0;
    for (var i = 0; i < 366; i++) {
      if (!_recordComplete(DailyChallengePage.recordKey(day))) break;
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final quranProgress = (_pages / _goal).clamp(0.0, 1.0).toDouble();
    final score = ((_done.length + quranProgress) / 6).clamp(0.0, 1.0).toDouble();
    final complete = _done.length == 5 && _pages >= _goal;
    final streak = _streak();
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('تحدي اليوم'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Panel(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF064C3B), Color(0xFF0B7655), Color(0xFF123F35)],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.flag_rounded, color: kGold, size: 22),
                SizedBox(width: 8),
                Expanded(child: Text(AppLocale.tr('خطوة صغيرة كل يوم'), style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700))),
                Text('${arNum(today.day)} / ${arNum(today.month)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
              SizedBox(height: 14),
              Text(complete ? AppLocale.tr('أحسنت، أنجزت تحدي اليوم!') : AppLocale.tr('اجعل يومك أقرب إلى الطاعة'),
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text(AppLocale.tr('تابع ورد القرآن والصلوات الخمس، وسجّل إنجازك بنفسك.'),
                  style: TextStyle(color: Colors.white70, height: 1.5)),
              SizedBox(height: 18),
              Row(children: [
                Expanded(child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(value: score, minHeight: 9,
                      backgroundColor: Colors.white.withValues(alpha: .17), color: kGold),
                )),
                SizedBox(width: 12),
                Text('${arNum((score * 100).round())}$_pct', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ]),
              SizedBox(height: 8),
              Text(_completionLabel, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          Row(children: [
            _statCard(Icons.menu_book_rounded, '${arNum(_pages)}', 'صفحة مقروءة'),
            SizedBox(width: 10),
            _statCard(Icons.mosque_rounded, '${arNum(_done.length)}/${arNum(5)}', 'صلوات مسجّلة'),
            SizedBox(width: 10),
            _statCard(Icons.local_fire_department_rounded, '${arNum(streak)}', 'أيام متتالية'),
          ]),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 42, height: 42,
                  decoration: BoxDecoration(color: kGold.withValues(alpha: .15), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.menu_book_rounded, color: kGold)),
                SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppLocale.tr('ورد القرآن الكريم'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  Text(AppLocale.tr('سجّل عدد الصفحات التي قرأتها اليوم'), style: TextStyle(color: Colors.grey, fontSize: 12)),
                ])),
                TextButton(onPressed: _editGoal, child: Text(AppLocale.tr('تعديل الهدف'))),
              ]),
              SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(arNum(_pages), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kGold)),
                Padding(padding: const EdgeInsets.only(bottom: 7, right: 5), child: Text(AppLocale.isEnglish ? 'of ${arNum(_goal)} pages' : 'من ${arNum(_goal)} صفحة', style: const TextStyle(color: Colors.grey))),
                const Spacer(),
                Text('${arNum((quranProgress * 100).round())}$_pct', style: TextStyle(fontWeight: FontWeight.w800, color: iconGreen(context))),
              ]),
              SizedBox(height: 9),
              ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: quranProgress, minHeight: 8)),
              SizedBox(height: 15),
              Row(children: [
                IconButton.filledTonal(
                  tooltip: AppLocale.tr('إنقاص صفحة'),
                  onPressed: _pages > 0 ? () => _changePages(-1) : null,
                  icon: Icon(Icons.remove_rounded),
                ),
                SizedBox(width: 8),
                Expanded(child: FilledButton.icon(
                  onPressed: _pages < 604 ? () => _changePages(1) : null,
                  icon: Icon(Icons.add_rounded),
                  label: Text(AppLocale.tr('سجّلت قراءة صفحة')),
                )),
                SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: AppLocale.tr('إضافة خمس صفحات'),
                  onPressed: _pages <= 599 ? () => _changePages(5) : null,
                  icon: Icon(Icons.library_add_rounded),
                ),
              ]),
              SizedBox(height: 4),
              Text(AppLocale.tr('استخدم زر الصفحة الواحدة أو أضف خمس صفحات دفعة واحدة.'),
                  style: TextStyle(color: Colors.grey, fontSize: 11)),
            ]),
          ),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.mosque_rounded, color: kGold, size: 25),
                SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppLocale.tr('صلوات اليوم'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  Text(AppLocale.tr('ضع علامة بعد أداء كل صلاة'), style: TextStyle(color: Colors.grey, fontSize: 12)),
                ])),
                Text('${arNum(_done.length)}/${arNum(5)}', style: TextStyle(fontWeight: FontWeight.w900, color: iconGreen(context))),
              ]),
              SizedBox(height: 8),
              for (final prayer in _prayers) ...[
                CheckboxListTile(
                  value: _done.contains(prayer.id),
                  onChanged: (v) => _togglePrayer(prayer.id, v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  secondary: CircleAvatar(
                    radius: 18,
                    backgroundColor: (_done.contains(prayer.id) ? kGreen : kGold).withValues(alpha: .12),
                    child: Icon(prayer.icon, size: 19, color: _done.contains(prayer.id) ? iconGreen(context) : kGold),
                  ),
                  title: Text(AppLocale.isEnglish ? _englishPrayer(prayer.id) : prayer.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(_done.contains(prayer.id) ? AppLocale.tr('تم تسجيل الصلاة') : (AppLocale.isEnglish ? 'Prayer ${_englishPrayer(prayer.id)}' : prayer.hint),
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  dense: true,
                  activeColor: iconGreen(context),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                if (prayer.id != 'isha') Divider(height: 1, indent: 52),
              ],
            ]),
          ),
          Panel(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.favorite_rounded, color: kGold),
              SizedBox(width: 10),
              Expanded(child: Text(AppLocale.tr('لا تجعل التحدي سببًا للضغط؛ اختر وردًا تستطيع الاستمرار عليه، والمواظبة أهم من كثرة العمل.'),
                  style: TextStyle(height: 1.6))),
            ]),
          ),
        ],
      ),
    );
  }

  String get _pct => Store.western ? '%' : '٪';

  String get _completionLabel => AppLocale.isEnglish
      ? '${_done.length} of 5 prayers completed, and ${_pages} of ${_goal} Quran pages read'
      : 'اكتملت ${arNum(_done.length)} صلوات، و${arNum(_pages)} من ${arNum(_goal)} صفحة من وردك';

  String _englishPrayer(String id) => const {
    'fajr':'Fajr', 'dhuhr':'Dhuhr', 'asr':'Asr', 'maghrib':'Maghrib', 'isha':'Isha',
  }[id] ?? id;

  Widget _statCard(IconData icon, String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .7)),
      ),
      child: Column(children: [
        Icon(icon, size: 19, color: kGold),
        SizedBox(height: 5),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900), maxLines: 1),
        SizedBox(height: 2),
        Text(AppLocale.tr(label), style: const TextStyle(fontSize: 10, color: Colors.grey), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );
}
