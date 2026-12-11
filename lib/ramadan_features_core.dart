part of 'ramadan_features.dart';

class _Mini extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _Mini(this.icon, this.value, this.label);
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
        child: Column(children: [
          Icon(icon, color: c.gold, size: 20),
          const SizedBox(height: 6),
          FittedBox(child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c.gold))),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: c.sub, height: 1.25)),
        ]),
      ),
    );
  }
}

Widget _statsRow(List<Widget> items) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: items));

/// تقويم شهري لأيام رمضان: يبدأ اليوم الأول تحت يوم الأسبوع الصحيح.
class _MonthCalendar extends StatelessWidget {
  final RamadanSeason season;
  final Set<int> done;
  final int open, today;
  final bool lastTen, showMissed;
  final void Function(int day)? onTap;
  const _MonthCalendar({required this.season, required this.done, required this.open, required this.today, this.lastTen = false, this.showMissed = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final en = AppLocale.isEnglish;
    final wd = season.start.weekday; // 1 = الاثنين … 7 = الأحد
    final offset = en ? wd % 7 : (wd + 1) % 7; // الأسبوع يبدأ بالسبت (عربي) أو الأحد (إنجليزي)
    final names = en ? ['S', 'M', 'T', 'W', 'T', 'F', 'S'] : ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];
    return RCard(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      child: Column(children: [
        Row(children: [
          for (final n in names) Expanded(child: Text(n, textAlign: TextAlign.center, style: TextStyle(color: c.gold, fontWeight: FontWeight.w800, fontSize: 12.5))),
        ]),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: offset + season.days,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: .9),
          itemBuilder: (_, i) => i < offset ? const SizedBox.shrink() : _cell(context, c, i - offset + 1),
        ),
      ]),
    );
  }

  Widget _cell(BuildContext context, RC c, int d) {
    final isDone = done.contains(d);
    final ten = lastTen && d > 20;
    final enabled = d <= open && onTap != null;
    final isToday = d == today;
    final missed = showMissed && !isDone && today > 0 && d < today;
    final g = season.date(d);
    return Semantics(
      button: true,
      selected: isDone,
      enabled: enabled,
      label: '${rt('اليوم', 'Day')} $d',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: isDone ? const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kGreen, Color(0xFF0D7957)]) : null,
          color: isDone ? null : (isToday ? kGold.withValues(alpha: c.dark ? .12 : .16) : c.card),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ten ? kGold : (isToday ? c.gold : c.border), width: ten || isToday ? 1.6 : 1),
          boxShadow: isDone ? [BoxShadow(color: kGreen.withValues(alpha: .28), blurRadius: 8, offset: const Offset(0, 3))] : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            splashColor: kGold.withValues(alpha: .2),
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    onTap!(d);
                  }
                : null,
            child: Stack(alignment: Alignment.center, children: [
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                FittedBox(
                  child: Text(arNum(d),
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: isDone ? Colors.white : (enabled || onTap == null ? c.text : c.sub.withValues(alpha: .55)))),
                ),
                FittedBox(child: Text(arNum(g.day), style: TextStyle(fontSize: 9, color: isDone ? Colors.white70 : c.sub))),
              ]),
              if (isDone) const PositionedDirectional(top: 2, end: 3, child: Icon(Icons.check_rounded, size: 11, color: kGold)),
              if (ten && !isDone) PositionedDirectional(top: 2, end: 3, child: Icon(Icons.star_rounded, size: 10, color: c.gold)),
              if (missed) PositionedDirectional(bottom: 3, child: Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.redAccent.withValues(alpha: .7)))),
            ]),
          ),
        ),
      ),
    );
  }
}

Widget _legend(BuildContext context, List<List<Object>> items) {
  final c = RC.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Wrap(spacing: 14, runSpacing: 6, alignment: WrapAlignment.center, children: [
      for (final it in items)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(shape: BoxShape.circle, color: it[0] as Color)),
          const SizedBox(width: 5),
          Text(it[1] as String, style: TextStyle(color: c.sub, fontSize: 11.5)),
        ]),
    ]),
  );
}

// ───────────────────────── متابعة الصيام ─────────────────────────
class FastingPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const FastingPage({super.key, required this.season, required this.readOnly});
  @override
  State<FastingPage> createState() => _FastingPageState();
}

class _FastingPageState extends State<FastingPage> {
  late final _data = RamadanData(widget.season.year);

  Future<void> _toggle(int d) async {
    await _data.toggle('fast', d);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final s = widget.season;
    final done = _data.values('fast').where((d) => d >= 1 && d <= s.days).toSet();
    final open = _lastOpenDay(s, widget.readOnly);
    final today = _todayNo(s, widget.readOnly);
    final passed = widget.readOnly ? s.days : (today - 1).clamp(0, s.days).toInt();
    final missed = [for (var d = 1; d <= passed; d++) if (!done.contains(d)) d].length;
    final ratio = (done.length / s.days).clamp(0.0, 1.0).toDouble();
    final canLogToday = !widget.readOnly && today >= 1 && today <= s.days && today <= open;
    final todayDone = done.contains(today);
    return RPage(title: rt('متابعة الصيام', 'Fasting tracker'), children: [
      RCard(
        child: Row(children: [
          RRing(value: ratio, size: 86, stroke: 9, center: Text(arNum('${(ratio * 100).round()}%'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c.gold))),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${arNum(done.length)} / ${arNum(s.days)}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: c.gold)),
              const SizedBox(height: 4),
              Text(rt('نسبة إنجاز الصيام هذا الشهر', 'Fasting completion this month'), style: TextStyle(color: c.sub, height: 1.5, fontSize: 13)),
            ]),
          ),
        ]),
      ),
      _statsRow([
        _Mini(Icons.check_circle_rounded, arNum(done.length), rt('أيام صُمتها', 'Days fasted')),
        _Mini(Icons.event_busy_rounded, arNum(missed), rt('أيام لم تُسجَّل', 'Not logged')),
        if (!widget.readOnly) _Mini(Icons.local_fire_department_rounded, arNum(_currentStreak(done, today)), rt('سلسلة حالية', 'Current streak')),
        _Mini(Icons.emoji_events_rounded, arNum(_bestStreak(done, s.days)), rt('أطول سلسلة', 'Best streak')),
      ]),
      if (canLogToday)
        RCard(
          highlight: todayDone,
          onTap: () => _toggle(today),
          child: Row(children: [
            RIconBadge(todayDone ? Icons.verified_rounded : Icons.today_rounded),
            const SizedBox(width: 14),
            Expanded(
              child: Text(todayDone ? rt('صمتَ اليوم ${arNum(today)} — تقبّل الله', 'Day $today fasted — may Allah accept it') : rt('سجّل صيام اليوم ${arNum(today)}', 'Log today\'s fast (day $today)'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.4)),
            ),
            Icon(todayDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: c.gold),
          ]),
        ),
      RSection(rt('تقويم الشهر', 'Month calendar')),
      _MonthCalendar(season: s, done: done, open: open, today: today, showMissed: true, onTap: widget.readOnly ? null : _toggle),
      _legend(context, [
        [kGreen, rt('صمت', 'Fasted')],
        [kGold, rt('اليوم', 'Today')],
        [Colors.redAccent, rt('لم يُسجَّل', 'Not logged')],
      ]),
      Text(widget.readOnly ? '' : rt('اضغط على اليوم لتسجيله أو إلغاء تسجيله.', 'Tap a day to log or unlog it.'), textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12)),
    ]);
  }
}

// ───────────────────────── التراويح والقيام ─────────────────────────
class NightsPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const NightsPage({super.key, required this.season, required this.readOnly});
  @override
  State<NightsPage> createState() => _NightsPageState();
}

class _NightsPageState extends State<NightsPage> {
  late final _data = RamadanData(widget.season.year);

  /// تراويح: ما سُجّل صراحةً + سجلات قديمة لم تُفصَّل.
  Set<int> _tar() {
    final night = _data.values('night'), tar = _data.values('tar'), qiy = _data.values('qiy');
    return {...tar, ...night.where((d) => !tar.contains(d) && !qiy.contains(d))};
  }

  Future<void> _edit(int d) async {
    final c = RC.of(context);
    var tar = _tar().contains(d), qiy = _data.values('qiy').contains(d);
    final g = widget.season.date(d);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Future<void> save() async {
            await _data.setIn('tar', d, tar);
            await _data.setIn('qiy', d, qiy);
            await _data.setIn('night', d, tar || qiy);
            if (mounted) setState(() {});
          }

          Widget row(IconData icon, String title, bool v, void Function(bool) change) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: v ? kGold.withValues(alpha: .1) : null, borderRadius: BorderRadius.circular(16), border: Border.all(color: v ? kGold : c.border)),
                child: Row(children: [
                  RIconBadge(icon, size: 38),
                  const SizedBox(width: 12),
                  Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: c.text))),
                  Switch(
                    value: v,
                    thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGold : c.sub),
                    trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGreen : c.track),
                    onChanged: (x) {
                      HapticFeedback.selectionClick();
                      setSheet(() => change(x));
                      save();
                    },
                  ),
                ]),
              );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 42, height: 4, decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 16),
                Text(rt('ليلة ${arNum(d)} من رمضان', 'Night $d of Ramadan'), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: c.gold)),
                const SizedBox(height: 4),
                Text(gDate(g), style: TextStyle(color: c.sub, fontSize: 12.5)),
                const SizedBox(height: 16),
                row(Icons.nights_stay_rounded, rt('صلاة التراويح', 'Taraweeh prayer'), tar, (x) => tar = x),
                row(Icons.bedtime_rounded, rt('قيام الليل / التهجد', 'Qiyam / Tahajjud'), qiy, (x) => qiy = x),
              ]),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final s = widget.season;
    final night = _data.values('night').where((d) => d >= 1 && d <= s.days).toSet();
    final open = _lastOpenDay(s, widget.readOnly);
    final today = _todayNo(s, widget.readOnly);
    final tarN = _tar().where((d) => d <= s.days).length;
    final qiyN = _data.values('qiy').where((d) => d <= s.days).length;
    final ten = night.where((d) => d > 20).length;
    final tenTotal = math.max(0, s.days - 20);
    final odd = [for (final d in [21, 23, 25, 27, 29]) if (d <= s.days && night.contains(d)) d].length;
    final ratio = (night.length / s.days).clamp(0.0, 1.0).toDouble();
    final canLogToday = !widget.readOnly && today >= 1 && today <= s.days && today <= open;
    return RPage(title: rt('التراويح والقيام', 'Taraweeh & Qiyam'), children: [
      RCard(
        child: Row(children: [
          RRing(value: ratio, size: 86, stroke: 9, center: Text(arNum('${(ratio * 100).round()}%'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c.gold))),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${arNum(night.length)} / ${arNum(s.days)}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: c.gold)),
              const SizedBox(height: 4),
              Text(rt('ليالٍ أحييتها بالتراويح أو القيام', 'Nights revived with Taraweeh or Qiyam'), style: TextStyle(color: c.sub, height: 1.5, fontSize: 13)),
            ]),
          ),
        ]),
      ),
      _statsRow([
        _Mini(Icons.nights_stay_rounded, arNum(tarN), rt('ليالي التراويح', 'Taraweeh')),
        _Mini(Icons.bedtime_rounded, arNum(qiyN), rt('ليالي القيام', 'Qiyam')),
        _Mini(Icons.star_rounded, '${arNum(ten)}/${arNum(tenTotal)}', rt('العشر الأواخر', 'Last ten')),
        _Mini(Icons.local_fire_department_rounded, arNum(_bestStreak(night, s.days)), rt('أطول سلسلة', 'Best streak')),
      ]),
      if (s.days >= 29)
        RCard(
          child: Row(children: [
            const RIconBadge(Icons.auto_awesome_rounded, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(rt('الليالي الوترية للعشر الأواخر: ${arNum(odd)} من ${arNum(5)}', 'Odd nights of the last ten: $odd of 5'), style: const TextStyle(fontWeight: FontWeight.w800, height: 1.5)),
            ),
          ]),
        ),
      if (canLogToday)
        RCard(
          highlight: night.contains(today),
          onTap: () => _edit(today),
          child: Row(children: [
            RIconBadge(night.contains(today) ? Icons.verified_rounded : Icons.edit_note_rounded),
            const SizedBox(width: 14),
            Expanded(child: Text(rt('سجّل ليلة ${arNum(today)}', 'Log night $today'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: c.gold),
          ]),
        ),
      RSection(rt('تقويم الليالي', 'Nights calendar')),
      _MonthCalendar(season: s, done: night, open: open, today: today, lastTen: true, onTap: widget.readOnly ? null : _edit),
      Text(widget.readOnly ? '' : rt('اضغط على الليلة لتسجيل التراويح أو القيام. العشر الأواخر محاطة بالذهبي.', 'Tap a night to log Taraweeh or Qiyam. The last ten are outlined in gold.'),
          textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12, height: 1.5)),
    ]);
  }
}

// ───────────────────────── ختمة رمضان ─────────────────────────
class KhatmaPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const KhatmaPage({super.key, required this.season, required this.readOnly});
  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  late final _data = RamadanData(widget.season.year);
  static const _total = 604; // صفحات المصحف

  int _pagesOn(int d) => _data.number('pg_$d').round();

  int _pagesAll() {
    var t = 0;
    for (var d = 1; d <= widget.season.days; d++) {
      t += _pagesOn(d);
    }
    return t;
  }

  Future<void> _setPages(int day, int v) async {
    final others = _pagesAll() - _pagesOn(day);
    final allowed = math.max(0, _total - others);
    await _data.setNumber('pg_$day', v.clamp(0, allowed).toInt());
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final s = widget.season;
    final now = DateTime.now();
    final done = _data.values('juz').where((j) => j >= 1 && j <= 30).toSet();
    final rawDay = s.dayOf(now);
    final day = rawDay.clamp(1, s.days).toInt();
    final target = (day * 30 / s.days).ceil();
    final canLog = !widget.readOnly && (rawDay >= 1 || kDevMode) && rawDay <= s.days + (kDevMode ? 99 : 0);
    final logged = _pagesAll();
    final eff = done.length >= 30 ? _total : math.max(logged, done.length * 20).clamp(0, _total).toInt();
    final ratio = eff / _total;
    final daysLeft = widget.readOnly ? 0 : math.max(1, s.days - day + 1);
    final remaining = _total - eff;
    final wird = remaining <= 0 || widget.readOnly ? 0 : (remaining / daysLeft).ceil();
    final expected = (_total * day / s.days).ceil();
    final diff = eff - expected;
    final today = _pagesOn(day);
    return RPage(title: rt('ختمة رمضان', 'Ramadan Khatmah'), children: [
      RCard(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
        child: Row(children: [
          RRing(
            value: ratio,
            size: 92,
            stroke: 9,
            center: Text(arNum('${(ratio * 100).floor()}%'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: kGold)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rt('${arNum(eff)} من ${arNum(_total)} صفحة', '$eff of $_total pages'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white, height: 1.4)),
              const SizedBox(height: 4),
              Text(rt('أتممت ${arNum(done.length)} من ${arNum(30)} جزءًا', '${done.length} of 30 juz completed'), style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5)),
              if (!widget.readOnly) ...[
                const SizedBox(height: 4),
                Text(rt('لتختم مع نهاية الشهر: ${arNum(target)} جزءًا حتى اليوم', 'To finish this month: $target juz by today'), style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5)),
              ],
            ]),
          ),
        ]),
      ),
      _statsRow([
        _Mini(Icons.auto_stories_rounded, arNum(eff), rt('صفحات مقروءة', 'Pages read')),
        _Mini(Icons.flag_rounded, arNum(remaining), rt('صفحات متبقية', 'Pages left')),
        if (!widget.readOnly) _Mini(Icons.today_rounded, arNum(wird), rt('الورد اليومي', 'Daily wird')),
        if (!widget.readOnly) _Mini(Icons.hourglass_bottom_rounded, arNum(daysLeft), rt('أيام متبقية', 'Days left')),
      ]),
      if (!widget.readOnly)
        RCard(
          child: Column(children: [
            Row(children: [
              const RIconBadge(Icons.edit_note_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(child: Text(rt('قراءتك اليوم (صفحات)', 'Pages read today'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            ]),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton.outlined(
                tooltip: rt('إنقاص صفحة', 'Remove a page'),
                onPressed: canLog && today > 0 ? () => _setPages(day, today - 1) : null,
                icon: const Icon(Icons.remove_rounded),
                color: c.gold,
              ),
              SizedBox(
                width: 110,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(arNum(today), key: ValueKey(today), textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: c.gold)),
                ),
              ),
              IconButton.outlined(
                tooltip: rt('إضافة صفحة', 'Add a page'),
                onPressed: canLog ? () => _setPages(day, today + 1) : null,
                icon: const Icon(Icons.add_rounded),
                color: c.gold,
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, alignment: WrapAlignment.center, children: [
              for (final n in [5, 10, 20])
                ActionChip(
                  label: Text('+${arNum(n)}', style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
                  backgroundColor: c.card,
                  side: BorderSide(color: kGold.withValues(alpha: .6)),
                  onPressed: canLog ? () => _setPages(day, today + n) : null,
                ),
              if (wird > 0 && canLog)
                ActionChip(
                  avatar: Icon(Icons.flag_rounded, size: 16, color: c.gold),
                  label: Text(rt('الورد (${arNum(wird)})', 'Wird ($wird)'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
                  backgroundColor: c.card,
                  side: BorderSide(color: kGold.withValues(alpha: .6)),
                  onPressed: () => _setPages(day, wird),
                ),
            ]),
            if (!canLog)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(rt('يبدأ تسجيل الصفحات مع أول يوم من رمضان.', 'Page logging starts on the first day of Ramadan.'), style: TextStyle(color: c.sub, fontSize: 12))),
            const SizedBox(height: 8),
            Text(
              diff >= 0 ? rt('أنت على الخطة${diff > 0 ? ' وتتقدم بـ ${arNum(diff)} صفحة' : ''}', 'You are on track${diff > 0 ? ' and $diff pages ahead' : ''}') : rt('متأخر ${arNum(-diff)} صفحة عن خطة الختمة', 'Behind the plan by ${-diff} pages'),
              textAlign: TextAlign.center,
              style: TextStyle(color: diff >= 0 ? c.green : Colors.orange, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ]),
        ),
      RSection(rt('الأجزاء', 'Juz')),
      LayoutBuilder(
        builder: (context, box) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 30,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: box.maxWidth > 520 ? 6 : 5, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .92),
          itemBuilder: (_, i) {
            final j = i + 1;
            final isDone = done.contains(j);
            final due = !widget.readOnly && !isDone && j <= target;
            return Semantics(
              button: true,
              selected: isDone,
              enabled: !widget.readOnly,
              label: rt('الجزء ${arNum(j)}', 'Juz $j'),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  gradient: isDone ? const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kGreen, Color(0xFF0D7957)]) : null,
                  color: isDone ? null : c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: due ? kGold : c.border, width: due ? 1.6 : 1),
                  boxShadow: isDone ? [BoxShadow(color: kGreen.withValues(alpha: .3), blurRadius: 10, offset: const Offset(0, 4))] : null,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    splashColor: kGold.withValues(alpha: .2),
                    onTap: widget.readOnly
                        ? null
                        : () async {
                            HapticFeedback.selectionClick();
                            await _data.toggle('juz', j);
                            if (mounted) setState(() {});
                          },
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(isDone ? Icons.check_circle_rounded : Icons.menu_book_rounded, size: 17, color: isDone ? kGold : c.gold.withValues(alpha: .7)),
                      const SizedBox(height: 4),
                      Text(arNum(j), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isDone ? Colors.white : c.text)),
                      Text(rt('جزء', 'Juz'), style: TextStyle(fontSize: 10, color: isDone ? Colors.white70 : c.sub)),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

// ───────────────────────── أعمال الخير ─────────────────────────
const _deeds = [
  ['الصدقة', 'Charity'],
  ['تفطير صائم', 'Providing iftar to a fasting person'],
  ['صلة الرحم', 'Keeping family ties'],
  ['الدعاء للوالدين', 'Praying for parents'],
  ['حفظ اللسان', 'Guarding the tongue'],
  ['مساعدة محتاج', 'Helping someone in need'],
];

const _deedIcons = [
  Icons.savings_rounded,
  Icons.restaurant_rounded,
  Icons.diversity_3_rounded,
  Icons.favorite_rounded,
  Icons.record_voice_over_rounded,
  Icons.back_hand_rounded,
];

