part of 'ramadan_features.dart';

class _RamadanExtrasStore {
  final int year;
  late final Map<String, dynamic> _data = _read();

  _RamadanExtrasStore(this.year);

  String get _key => 'ramExtras_$year';

  Map<String, dynamic> _read() {
    try {
      final raw = Store.p.getString(_key);
      if (raw == null || raw.isEmpty) return {};
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> _save() => Store.p.setString(_key, jsonEncode(_data));

  List<Map<String, dynamic>> get customTasks {
    final raw = _data['customTasks'];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static const List<Map<String, String>> defaults = [
    {'id': 'quran', 'ar': 'قراءة ورد القرآن', 'en': 'Read the daily Quran portion'},
    {'id': 'morning', 'ar': 'أذكار الصباح', 'en': 'Morning adhkar'},
    {'id': 'evening', 'ar': 'أذكار المساء', 'en': 'Evening adhkar'},
    {'id': 'good', 'ar': 'عمل خير أو صدقة', 'en': 'A good deed or charity'},
    {'id': 'dua', 'ar': 'الدعاء والاستغفار', 'en': 'Make dua and seek forgiveness'},
  ];

  List<Map<String, dynamic>> get tasks => [
        ...defaults.map((e) => <String, dynamic>{...e, 'custom': false}),
        ...customTasks.map((e) => <String, dynamic>{...e, 'custom': true}),
      ];

  Set<int> taskDays(String id) {
    final stored = _data['taskDays'];
    if (stored is! Map) return <int>{};
    final raw = stored[id];
    if (raw is! List) return <int>{};
    return {for (final v in raw) if (v is num) v.toInt()};
  }

  Future<void> setTaskDone(String id, int day, bool done) async {
    final stored = _data['taskDays'];
    final all = stored is Map ? Map<String, dynamic>.from(stored) : <String, dynamic>{};
    final rawDays = all[id];
    final days = <int>{if (rawDays is List) for (final v in rawDays) if (v is num) v.toInt()};
    if (done) {
      days.add(day);
    } else {
      days.remove(day);
    }
    all[id] = days.toList()..sort();
    _data['taskDays'] = all;
    await _save();
  }

  Future<void> addTask(String ar, String en) async {
    final tasks = customTasks;
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    tasks.add({'id': id, 'ar': ar, 'en': en.isEmpty ? ar : en});
    _data['customTasks'] = tasks;
    await _save();
  }

  Future<void> removeTask(String id) async {
    final tasks = customTasks..removeWhere((e) => '${e['id']}' == id);
    _data['customTasks'] = tasks;
    final stored = _data['taskDays'];
    final all = stored is Map ? Map<String, dynamic>.from(stored) : <String, dynamic>{};
    all.remove(id);
    _data['taskDays'] = all;
    await _save();
  }

  Set<String> get favoriteCards {
    final raw = _data['favoriteCards'];
    return raw is List ? {for (final e in raw) '$e'} : <String>{};
  }

  Future<void> toggleFavoriteCard(String id) async {
    final favs = favoriteCards;
    if (!favs.remove(id)) favs.add(id);
    _data['favoriteCards'] = favs.toList();
    await _save();
  }
}

int _ramadanDay(RamadanSeason s, bool readOnly) {
  if (readOnly) return 1;
  final day = s.dayOf(DateTime.now());
  return day.clamp(1, s.days).toInt();
}

int _ramadanOpenDay(RamadanSeason s, bool readOnly) {
  if (readOnly) return s.days;
  if (kDevMode) return s.days;
  return s.dayOf(DateTime.now()).clamp(0, s.days).toInt();
}

int _deedTotal(RamadanData data, int days) {
  var total = 0;
  for (var d = 1; d <= days; d++) {
    total += data.values('deeds_$d').length;
  }
  return total;
}

int _taskTotal(_RamadanExtrasStore extra, int days) {
  var total = 0;
  for (final task in extra.tasks) {
    total += extra.taskDays('${task['id']}').where((d) => d >= 1 && d <= days).length;
  }
  return total;
}

class AchievementsPage extends StatelessWidget {
  final RamadanSeason season;
  final bool readOnly;
  const AchievementsPage({super.key, required this.season, required this.readOnly});

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final data = RamadanData(season.year);
    final extra = _RamadanExtrasStore(season.year);
    final fast = data.values('fast').where((d) => d >= 1 && d <= season.days).length;
    final nights = data.values('night').where((d) => d >= 1 && d <= season.days).length;
    final juz = data.values('juz').where((d) => d >= 1 && d <= 30).length;
    var pages = 0;
    for (var d = 1; d <= season.days; d++) {
      pages += data.number('pg_$d').round();
    }
    final deeds = _deedTotal(data, season.days);
    final tasks = _taskTotal(extra, season.days);
    final score = [
      fast / season.days,
      nights / season.days,
      juz / 30,
      pages / 604,
      deeds / math.max(1, season.days * 3),
      tasks / math.max(1, season.days * 3),
    ].map((v) => v.clamp(0.0, 1.0)).reduce((a, b) => a + b) / 6;
    final achievements = <List<Object>>[
      [Icons.flag_rounded, rt('بداية مباركة', 'A good start'), rt('سجّلت أول إنجاز لك', 'You recorded your first achievement'), fast + nights + juz + pages + deeds + tasks > 0],
      [Icons.wb_sunny_rounded, rt('أسبوع من الصيام', 'A week of fasting'), rt('سجّلت ٧ أيام صيام', 'Logged 7 fasting days'), fast >= 7],
      [Icons.nights_stay_rounded, rt('قائم بالليل', 'Night worshipper'), rt('سجّلت ٥ ليالٍ من القيام أو التراويح', 'Logged 5 nights of prayer'), nights >= 5],
      [Icons.menu_book_rounded, rt('رفيق القرآن', 'Quran companion'), rt('أكملت جزءًا واحدًا على الأقل', 'Completed at least one juz'), juz >= 1 || pages >= 20],
      [Icons.auto_stories_rounded, rt('ختمة مكتملة', 'Khatmah completed'), rt('أكملت ٣٠ جزءًا أو ٦٠٤ صفحات', 'Completed 30 juz or 604 pages'), juz >= 30 || pages >= 604],
      [Icons.volunteer_activism_rounded, rt('صاحب خير', 'Good deeds'), rt('سجّلت ١٠ أعمال خير', 'Recorded 10 good deeds'), deeds >= 10],
      [Icons.checklist_rounded, rt('مواظب على أهدافك', 'Consistent planner'), rt('أنجزت ١٠ مهام شخصية', 'Completed 10 personal tasks'), tasks >= 10],
    ];
    return RPage(title: rt('إنجازات رمضان', 'Ramadan achievements'), children: [
      RCard(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
        child: Row(children: [
          RRing(value: score, size: 92, stroke: 9, center: Text('${(score * 100).round()}%', style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 19))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rt('ملخص إنجازاتك', 'Your progress'), style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(rt('مؤشر تقريبي يجمع سجلاتك في رمضان، وليس تقييمًا للعبادة.', 'An approximate overview of your Ramadan records, not a measure of worship.'), style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5)),
          ])),
        ]),
      ),
      _statsRow([
        _Mini(Icons.check_circle_rounded, arNum(fast), rt('أيام الصيام', 'Fasting days')),
        _Mini(Icons.nights_stay_rounded, arNum(nights), rt('ليالي القيام', 'Prayer nights')),
        _Mini(Icons.menu_book_rounded, arNum(juz), rt('الأجزاء', 'Juz')),
      ]),
      _statsRow([
        _Mini(Icons.auto_stories_rounded, arNum(pages), rt('الصفحات', 'Pages')),
        _Mini(Icons.volunteer_activism_rounded, arNum(deeds), rt('أعمال الخير', 'Good deeds')),
        _Mini(Icons.checklist_rounded, arNum(tasks), rt('المهام', 'Tasks')),
      ]),
      RSection(rt('الشارات', 'Achievements')),
      for (final item in achievements)
        RCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            RIconBadge(item[0] as IconData, size: 42),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item[1] as String, style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(item[2] as String, style: TextStyle(color: c.sub, fontSize: 12, height: 1.4)),
            ])),
            Icon(item[3] == true ? Icons.verified_rounded : Icons.lock_outline_rounded,
                color: item[3] == true ? c.gold : c.sub, size: 22),
          ]),
        ),
      if (readOnly)
        Text(rt('هذه إحصائيات محفوظة من رمضان السابق.', 'These are saved statistics from a previous Ramadan.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12)),
    ]);
  }
}

class DailyTasksPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const DailyTasksPage({super.key, required this.season, required this.readOnly});
  @override
  State<DailyTasksPage> createState() => _DailyTasksPageState();
}

class _DailyTasksPageState extends State<DailyTasksPage> {
  late final _extra = _RamadanExtrasStore(widget.season.year);
  late int _day = _ramadanDay(widget.season, widget.readOnly);

  Future<void> _addTask() async {
    final ar = TextEditingController();
    final en = TextEditingController();
    final c = RC.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.card,
        title: Text(rt('إضافة مهمة يومية', 'Add a daily task')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ar, autofocus: true, textDirection: TextDirection.rtl, decoration: InputDecoration(labelText: rt('اسم المهمة بالعربية', 'Task name in Arabic'))),
          const SizedBox(height: 10),
          TextField(controller: en, decoration: InputDecoration(labelText: rt('اسم المهمة بالإنجليزية (اختياري)', 'English name (optional)'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(rt('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ar.text.trim().isNotEmpty), child: Text(rt('إضافة', 'Add'))),
        ],
      ),
    );
    if (result == true) {
      await _extra.addTask(ar.text.trim(), en.text.trim());
      if (mounted) setState(() {});
    }
    ar.dispose();
    en.dispose();
  }

  Future<void> _toggle(String id, bool done) async {
    await _extra.setTaskDone(id, _day, done);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final open = _ramadanOpenDay(widget.season, widget.readOnly);
    final maxDay = widget.readOnly ? widget.season.days : math.max(1, open).toInt();
    final day = _day.clamp(1, maxDay).toInt();
    final tasks = _extra.tasks;
    final completed = tasks.where((t) => _extra.taskDays('${t['id']}').contains(day)).length;
    final canEdit = !widget.readOnly && day <= open;
    return RPage(title: rt('المهام اليومية', 'Daily tasks'), children: [
      RCard(
        child: Column(children: [
          Row(children: [
            IconButton(onPressed: day > 1 ? () => setState(() => _day = day - 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(child: Text(rt('اليوم ${arNum(day)} من رمضان', 'Ramadan day $day'), textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.gold))),
            IconButton(onPressed: day < maxDay ? () => setState(() => _day = day + 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          const SizedBox(height: 8),
          RBar(value: tasks.isEmpty ? 0 : completed / tasks.length),
          const SizedBox(height: 8),
          Text(rt('${arNum(completed)} من ${arNum(tasks.length)} مهام مكتملة', '$completed of ${tasks.length} tasks completed'), style: TextStyle(color: c.sub, fontWeight: FontWeight.w700)),
        ]),
      ),
      if (tasks.isEmpty)
        RCard(child: Text(rt('لا توجد مهام بعد.', 'No tasks yet.'), style: TextStyle(color: c.sub))),
      for (final task in tasks)
        RCard(
          highlight: _extra.taskDays('${task['id']}').contains(day),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Checkbox(
              value: _extra.taskDays('${task['id']}').contains(day),
              onChanged: canEdit ? (v) => _toggle('${task['id']}', v ?? false) : null,
              activeColor: kGreen,
              checkColor: kGold,
            ),
            Expanded(child: Text(AppLocale.isEnglish ? '${task['en']}' : '${task['ar']}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4))),
            if (task['custom'] == true && !widget.readOnly)
              IconButton(
                tooltip: rt('حذف المهمة', 'Delete task'),
                icon: Icon(Icons.delete_outline_rounded, color: c.sub),
                onPressed: () async {
                  await _extra.removeTask('${task['id']}');
                  if (mounted) setState(() {});
                },
              ),
          ]),
        ),
      if (!widget.readOnly)
        RGhostButton(icon: Icons.add_task_rounded, label: rt('إضافة مهمة مخصصة', 'Add a custom task'), onTap: _addTask),
      if (!canEdit && !widget.readOnly)
        Text(rt('يمكن تسجيل مهام اليوم بعد بداية رمضان.', 'Daily tasks can be checked once Ramadan begins.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12)),
    ]);
  }
}

class LastTenPage extends StatelessWidget {
  final RamadanSeason season;
  final bool readOnly;
  const LastTenPage({super.key, required this.season, required this.readOnly});

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final data = RamadanData(season.year);
    final nights = data.values('night');
    final open = _ramadanOpenDay(season, readOnly);
    final days = [for (var d = 21; d <= season.days; d++) d];
    const odd = {21, 23, 25, 27, 29};
    return RPage(title: rt('العشر الأواخر', 'The last ten nights'), children: [
      RCard(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
        child: Column(children: [
          const Icon(Icons.nightlight_round, color: kGold, size: 38),
          const SizedBox(height: 8),
          Text(rt('اجتهد في العشر الأواخر', 'Make the most of the last ten nights'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(rt('تُرجى ليلة القدر في العشر الأواخر، وتُطلب في الليالي الوترية خاصة، دون الجزم بليلة بعينها.', 'Laylat al-Qadr is sought in the last ten nights, especially the odd-numbered nights; no single night should be treated as certain.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 13)),
        ]),
      ),
      _statsRow([
        _Mini(Icons.star_rounded, arNum(odd.where((d) => d <= season.days).length), rt('ليالي وترية', 'Odd nights')),
        _Mini(Icons.check_circle_rounded, arNum(nights.where((d) => d >= 21 && d <= season.days).length), rt('ليالٍ مسجلة', 'Logged nights')),
        _Mini(Icons.nights_stay_rounded, arNum(math.max(0, season.days - 20)), rt('ليالي متاحة', 'Available nights')),
      ]),
      RSection(rt('ليالي العشر الأواخر', 'The last ten nights')),
      for (final d in days)
        RCard(
          highlight: odd.contains(d),
          child: Row(children: [
            RIconBadge(odd.contains(d) ? Icons.star_rounded : Icons.nights_stay_rounded, size: 42),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rt('ليلة ${arNum(d)} من رمضان', 'Night $d of Ramadan'), style: const TextStyle(fontWeight: FontWeight.w900)),
              Text(odd.contains(d) ? rt('ليلة وترية', 'Odd-numbered night') : rt('من ليالي العشر الأواخر', 'One of the last ten nights'), style: TextStyle(color: c.sub, fontSize: 12)),
            ])),
            Icon(nights.contains(d) ? Icons.verified_rounded : Icons.circle_outlined, color: nights.contains(d) ? c.gold : c.sub),
          ]),
        ),
      RCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(rt('دعاء ليلة القدر', 'Dua for Laylat al-Qadr'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          const Text('اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: TextStyle(fontSize: 21, height: 1.8)),
          const SizedBox(height: 6),
          Text(rt('رواه الترمذي وابن ماجه', 'Reported by al-Tirmidhi and Ibn Majah'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 11.5)),
        ]),
      ),
      if (open < 21 && !readOnly)
        Text(rt('تظهر متابعة الليالي عند دخول العشر الأواخر.', 'Tracking becomes available when the last ten nights begin.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12)),
    ]);
  }
}

class DailySummaryPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  final int? initialDay;
  const DailySummaryPage({super.key, required this.season, required this.readOnly, this.initialDay});
  @override
  State<DailySummaryPage> createState() => _DailySummaryPageState();
}

class _DailySummaryPageState extends State<DailySummaryPage> {
  late final _data = RamadanData(widget.season.year);
  late final _extra = _RamadanExtrasStore(widget.season.year);
  late int _day = widget.initialDay ?? _ramadanDay(widget.season, widget.readOnly);

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final open = _ramadanOpenDay(widget.season, widget.readOnly);
    final maxDay = widget.readOnly ? widget.season.days : math.max(1, open).toInt();
    final day = _day.clamp(1, maxDay).toInt();
    final fast = _data.values('fast').contains(day);
    final night = _data.values('night').contains(day);
    final pages = _data.number('pg_$day').round();
    final deeds = _data.values('deeds_$day').length;
    final tasks = _extra.tasks;
    final tasksDone = tasks.where((t) => _extra.taskDays('${t['id']}').contains(day)).length;
    final checks = [fast, night, pages > 0, deeds > 0, tasksDone > 0];
    final progress = checks.where((e) => e).length / checks.length;
    final rows = <List<Object>>[
      [Icons.wb_sunny_rounded, rt('الصيام', 'Fasting'), fast, rt('تم تسجيل الصيام', 'Fasting was logged')],
      [Icons.nights_stay_rounded, rt('التراويح أو القيام', 'Taraweeh or Qiyam'), night, rt('تم تسجيل قيام الليل', 'Night prayer was logged')],
      [Icons.menu_book_rounded, rt('قراءة القرآن', 'Quran reading'), pages > 0, rt('${arNum(pages)} صفحة مقروءة', '$pages pages read')],
      [Icons.volunteer_activism_rounded, rt('أعمال الخير', 'Good deeds'), deeds > 0, rt('${arNum(deeds)} أعمال مسجلة', '$deeds deeds logged')],
      [Icons.checklist_rounded, rt('المهام الشخصية', 'Personal tasks'), tasksDone > 0, rt('${arNum(tasksDone)} من ${arNum(tasks.length)} مهام', '$tasksDone of ${tasks.length} tasks')],
    ];
    return RPage(title: rt('ملخص اليوم', 'Daily summary'), children: [
      RCard(
        child: Column(children: [
          Row(children: [
            IconButton(onPressed: day > 1 ? () => setState(() => _day = day - 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(child: Text(rt('اليوم ${arNum(day)} من رمضان', 'Ramadan day $day'), textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c.gold))),
            IconButton(onPressed: day < maxDay ? () => setState(() => _day = day + 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
          ]),
          const SizedBox(height: 8),
          RRing(value: progress, size: 92, center: Text('${(progress * 100).round()}%', style: TextStyle(color: c.gold, fontWeight: FontWeight.w900, fontSize: 18))),
          const SizedBox(height: 8),
          Text(rt('${arNum(checks.where((e) => e).length)} من ٥ مجالات لها سجل اليوم', '${checks.where((e) => e).length} of 5 areas have a record today'), style: TextStyle(color: c.sub, fontWeight: FontWeight.w700)),
        ]),
      ),
      RSection(rt('تفاصيل اليوم', 'Day details')),
      for (final row in rows)
        RCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            RIconBadge(row[0] as IconData, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(row[1] as String, style: const TextStyle(fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(row[3] as String, style: TextStyle(color: c.sub, fontSize: 12)),
            ])),
            Icon(row[2] == true ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded, color: row[2] == true ? c.gold : c.sub),
          ]),
        ),
      Text(rt('يعرض هذا الملخص ما تم تسجيله داخل التطبيق فقط، ولا يعني تقييمًا لمقدار العبادة.', 'This summary reflects only what was logged in the app; it is not a measure of worship.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 11.5, height: 1.5)),
    ]);
  }
}

class RamadanHistoryPage extends StatelessWidget {
  final RamadanSeason season;
  final bool readOnly;
  const RamadanHistoryPage({super.key, required this.season, required this.readOnly});

  @override
  Widget build(BuildContext context) {
    final data = RamadanData(season.year);
    final extra = _RamadanExtrasStore(season.year);
    final maxDay = readOnly ? season.days : _ramadanOpenDay(season, false);
    final days = <int>[];
    for (var d = 1; d <= maxDay; d++) {
      final hasTasks = extra.tasks.any((t) => extra.taskDays('${t['id']}').contains(d));
      if (data.values('fast').contains(d) ||
          data.values('night').contains(d) ||
          data.values('deeds_$d').isNotEmpty ||
          data.number('pg_$d') > 0 ||
          hasTasks) {
        days.add(d);
      }
    }
    final c = RC.of(context);
    return RPage(title: rt('سجل الإنجازات', 'Achievement history'), children: [
      if (days.isEmpty)
        RCard(
          child: Row(children: [
            const RIconBadge(Icons.history_rounded),
            const SizedBox(width: 12),
            Expanded(child: Text(rt('ستظهر هنا الأيام التي تسجل فيها إنجازاتك خلال رمضان.', 'Days with recorded progress will appear here.'), style: TextStyle(color: c.sub, height: 1.5))),
          ]),
        ),
      for (final d in days.reversed)
        RCard(
          onTap: () => Navigator.push(context, rRoute(DailySummaryPage(season: season, readOnly: true, initialDay: d))),
          child: Row(children: [
            RIconBadge(Icons.calendar_today_rounded, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(rt('اليوم ${arNum(d)} من رمضان', 'Ramadan day $d'), style: const TextStyle(fontWeight: FontWeight.w900))),
            Text(rt('عرض الملخص', 'View summary'), style: TextStyle(color: c.gold, fontSize: 12, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: c.gold),
          ]),
        ),
    ]);
  }
}

class _RamadanCardContent {
  final String id, titleAr, titleEn, bodyAr, bodyEn, sourceAr, sourceEn;
  const _RamadanCardContent(this.id, this.titleAr, this.titleEn, this.bodyAr, this.bodyEn, this.sourceAr, this.sourceEn);
}

const _ramadanShareCards = <_RamadanCardContent>[
  _RamadanCardContent('greeting', 'رمضان مبارك', 'Ramadan Mubarak', 'رمضان مبارك، تقبّل الله منا ومنكم الصيام والقيام وصالح الأعمال.', 'Ramadan Mubarak. May Allah accept our fasting, prayers and good deeds.', 'تهنئة عامة', 'General greeting'),
  _RamadanCardContent('qadr', 'دعاء العفو', 'Dua for pardon', 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 'O Allah, You are Pardoning and love to pardon, so pardon me.', 'رواه الترمذي وابن ماجه', 'Reported by al-Tirmidhi and Ibn Majah'),
  _RamadanCardContent('q127', 'دعاء القبول', 'Prayer for acceptance', 'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ', 'Our Lord, accept this from us. You are the All-Hearing, the All-Knowing.', 'سورة البقرة: ١٢٧', 'Quran 2:127'),
  _RamadanCardContent('q201', 'خير الدنيا والآخرة', 'Good in this life and the next', 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', 'Our Lord, grant us good in this world and good in the Hereafter, and protect us from the punishment of the Fire.', 'سورة البقرة: ٢٠١', 'Quran 2:201'),
  _RamadanCardContent('worship', 'الإعانة على العبادة', 'Help in worship', 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ', 'O Allah, help me to remember You, thank You and worship You well.', 'رواه أبو داود والنسائي', 'Reported by Abu Dawud and al-Nasa’i'),
  _RamadanCardContent('accept', 'تقبّل الله طاعتكم', 'May your worship be accepted', 'تقبّل الله طاعتكم، وبارك لكم في أوقاتكم، وجعل أيامكم عامرة بالخير.', 'May Allah accept your worship, bless your time and fill your days with goodness.', 'عبارة دعائية عامة', 'General supplication'),
];

class RamadanCardsPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const RamadanCardsPage({super.key, required this.season, required this.readOnly});
  @override
  State<RamadanCardsPage> createState() => _RamadanCardsPageState();
}

class _RamadanCardsPageState extends State<RamadanCardsPage> {
  late final _extra = _RamadanExtrasStore(widget.season.year);
  int _selected = 0;
  final GlobalKey _cardKey = GlobalKey();

  Future<void> _share(_RamadanCardContent card) async {
    final text = '${card.titleAr}\n\n${card.bodyAr}\n\n${card.sourceAr}\n— نور الإسلام';
    try {
      final object = _cardKey.currentContext?.findRenderObject();
      if (object is RenderRepaintBoundary) {
        final image = await object.toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (bytes != null) {
          await Share.shareXFiles(
            [XFile.fromData(bytes.buffer.asUint8List(), mimeType: 'image/png', name: 'noor-islam-ramadan.png')],
            text: '${card.titleAr}\n${card.sourceAr}',
            subject: card.titleAr,
          );
          return;
        }
      }
    } catch (_) {
      // Fall back to sharing the card text if image export is unavailable.
    }
    await Share.share(text, subject: card.titleAr);
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final card = _ramadanShareCards[_selected];
    final favs = _extra.favoriteCards;
    return RPage(title: rt('بطاقات رمضانية', 'Ramadan cards'), children: [
      SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var i = 0; i < _ramadanShareCards.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(AppLocale.isEnglish ? _ramadanShareCards[i].titleEn : _ramadanShareCards[i].titleAr),
                  selected: _selected == i,
                  onSelected: (_) => setState(() => _selected = i),
                  showCheckmark: false,
                ),
              ),
          ],
        ),
      ),
      RepaintBoundary(
        key: _cardKey,
        child: RCard(
        padding: const EdgeInsets.all(22),
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid, Color(0xFF0C5B43)]),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(border: Border.all(color: kGold.withValues(alpha: .65), width: 1.2), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            const Icon(Icons.nightlight_round, color: kGold, size: 34),
            const SizedBox(height: 14),
            Text(AppLocale.isEnglish ? card.titleEn : card.titleAr, textAlign: TextAlign.center, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 22)),
            const SizedBox(height: 18),
            Text(AppLocale.isEnglish ? card.bodyEn : card.bodyAr, textAlign: TextAlign.center, textDirection: AppLocale.isEnglish ? TextDirection.ltr : TextDirection.rtl, style: const TextStyle(color: Colors.white, fontSize: 20, height: 1.9, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            Text(AppLocale.isEnglish ? card.sourceEn : card.sourceAr, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            const SizedBox(height: 14),
            const Divider(color: Colors.white24),
            const Text('NOOR ISLAM', style: TextStyle(color: kGold, letterSpacing: 2, fontWeight: FontWeight.w800, fontSize: 11)),
          ]),
        ),
      ),
      ),
      Row(children: [
        Expanded(child: RGhostButton(
          icon: favs.contains(card.id) ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          label: favs.contains(card.id) ? rt('إزالة من المحفوظة', 'Remove saved card') : rt('حفظ البطاقة', 'Save card'),
          onTap: () async {
            await _extra.toggleFavoriteCard(card.id);
            if (mounted) setState(() {});
          },
        )),
        const SizedBox(width: 8),
        Expanded(child: RGhostButton(icon: Icons.share_rounded, label: rt('مشاركة', 'Share'), onTap: () => _share(card))),
      ]),
      RSection(rt('البطاقات المحفوظة', 'Saved cards')),
      if (favs.isEmpty)
        RCard(child: Text(rt('لم تحفظ أي بطاقة بعد.', 'No cards saved yet.'), style: TextStyle(color: c.sub))),
      for (final saved in _ramadanShareCards.where((e) => favs.contains(e.id)))
        RCard(
          onTap: () => setState(() => _selected = _ramadanShareCards.indexOf(saved)),
          child: Row(children: [
            const RIconBadge(Icons.bookmark_rounded, size: 38),
            const SizedBox(width: 10),
            Expanded(child: Text(AppLocale.isEnglish ? saved.titleEn : saved.titleAr, style: const TextStyle(fontWeight: FontWeight.w800))),
            Icon(Icons.chevron_right_rounded, color: c.gold),
          ]),
        ),
      Text(rt('تُشارك البطاقة كصورة، مع بديل نصي إذا تعذّر تصدير الصورة.', 'The card is shared as an image, with a text fallback if image export is unavailable.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 11.5)),
    ]);
  }
}
