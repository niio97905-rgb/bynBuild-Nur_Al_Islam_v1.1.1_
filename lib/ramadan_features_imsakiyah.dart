part of 'ramadan_features.dart';

class ImsakiyahPage extends StatefulWidget {
  final RamadanSeason season;
  const ImsakiyahPage({super.key, required this.season});
  @override
  State<ImsakiyahPage> createState() => _ImsakiyahPageState();
}

class _ImsakiyahPageState extends State<ImsakiyahPage> {
  late Future<List<Map<String, DateTime>>> _future = _load();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// مواقيت كل أيام الشهر من Aladhan، وتُحفظ للعمل دون إنترنت.
  Future<List<Map<String, DateTime>>> _load() async {
    final s = widget.season;
    final months = <String, List<dynamic>>{};
    final out = <Map<String, DateTime>>[];
    for (var day = 1; day <= s.days; day++) {
      final date = s.date(day);
      final key = '${date.year}/${date.month}';
      months[key] ??= (await Net.json(
              'https://api.aladhan.com/v1/calendar/$key?latitude=${Loc.lat.toStringAsFixed(3)}&longitude=${Loc.lon.toStringAsFixed(3)}&method=${Store.method}',
              cacheFirst: true))['data'] as List<dynamic>;
      final timings = months[key]![date.day - 1]['timings'];
      DateTime parse(String name) {
        final raw = timings[name];
        final m = raw == null ? null : RegExp(r'(\d{1,2}):(\d{2})').firstMatch('$raw');
        if (m == null) {
          throw FormatException('Missing or invalid $name time for ${date.toIso8601String()}');
        }
        return DateTime(date.year, date.month, date.day, int.parse(m[1]!), int.parse(m[2]!));
      }

      out.add({'Imsak': parse('Imsak'), 'Fajr': parse('Fajr'), 'Maghrib': parse('Maghrib')});
    }
    // الجدولة محلية وتُستخدم معها بيانات الإمساكية نفسها حتى عند انقطاع الإنترنت.
    await Notifs.rescheduleRamadan(s.year, out);
    return out;
  }

  Widget _cells(List<String> cells, {bool bold = false, Color? color, double size = 12.5}) => Row(children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: i == 0 ? 1 : 2,
            child: Text(cells[i], textAlign: TextAlign.center, style: TextStyle(fontSize: size, fontWeight: bold ? FontWeight.w900 : FontWeight.w600, color: color)),
          ),
      ]);

  Widget _countdown(String label, Duration left, {double? progress, String? note}) {
    String p(int x) => arNum(x.toString().padLeft(2, '0'));
    final s = left.isNegative ? Duration.zero : left;
    final parts = [p(s.inDays), p(s.inHours % 24), p(s.inMinutes % 60), p(s.inSeconds % 60)];
    final units = [rt('يوم', 'Days'), rt('ساعة', 'Hours'), rt('دقيقة', 'Minutes'), rt('ثانية', 'Seconds')];
    return RCard(
      gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
      child: Column(children: [
        Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) const Padding(padding: EdgeInsets.symmetric(horizontal: 3), child: Text(':', style: TextStyle(color: kGold, fontSize: 22, fontWeight: FontWeight.w900))),
              SizedBox(
                width: 58,
                child: Column(children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(16), border: Border.all(color: kGold.withValues(alpha: .3))),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        parts[i],
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kGold, fontSize: 25, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(units[i], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
                ]),
              ),
            ],
          ]),
        ),
        if (progress != null) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: progress.clamp(0.0, 1.0).toDouble(), minHeight: 6, color: kGold, backgroundColor: Colors.white12),
          ),
          const SizedBox(height: 6),
          Text(rt('${arNum((progress.clamp(0.0, 1.0) * 100).round())}% من يوم الصيام مضى', '${(progress.clamp(0.0, 1.0) * 100).round()}% of today\'s fast has passed'), style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ],
        if (note != null) ...[
          const SizedBox(height: 10),
          Text(note, textAlign: TextAlign.center, style: const TextStyle(color: kGold, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.5)),
        ],
      ]),
    );
  }

  Widget _timeBox(RC c, IconData icon, String label, DateTime t, {bool strong = false}) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: strong ? kGold.withValues(alpha: c.dark ? .16 : .2) : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: strong ? kGold : c.border, width: strong ? 1.5 : 1),
          ),
          child: Column(children: [
            Icon(icon, size: 20, color: c.gold),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 11.5)),
            const SizedBox(height: 3),
            FittedBox(child: Text(hm(t), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: strong ? c.gold : c.text))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return FutureBuilder<List<Map<String, DateTime>>>(
      future: _future,
      builder: (ctx, snap) {
        final title = rt('إمساكية رمضان', 'Imsakiyah');
        if (snap.connectionState != ConnectionState.done) {
          return RPage(title: title, children: [
            const SizedBox(height: 120),
            Center(child: CircularProgressIndicator(color: c.gold)),
          ]);
        }
        if (snap.hasError) {
          return RPage(title: title, children: [
            const SizedBox(height: 60),
            ErrorBox(msg: errMsg(snap.error!), onRetry: () => setState(() => _future = _load())),
          ]);
        }
        final list = snap.data!;
        final now = DateTime.now();
        final today = widget.season.dayOf(now);
        final inRange = today >= 1 && today <= list.length;
        String? label, note;
        DateTime? target;
        double? progress;
        if (today < 1) {
          target = list.first['Fajr'];
          label = rt('الوقت المتبقي لأول فجر في رمضان', 'Time until the first Fajr of Ramadan');
        } else if (inRange) {
          final t = list[today - 1];
          if (now.isBefore(t['Fajr']!)) {
            target = t['Fajr'];
            label = rt('الوقت المتبقي للفجر (نهاية السحور)', 'Time until Fajr (end of suhoor)');
          } else if (now.isBefore(t['Maghrib']!)) {
            target = t['Maghrib'];
            label = rt('الوقت المتبقي للإفطار', 'Time until iftar');
            final total = t['Maghrib']!.difference(t['Fajr']!).inSeconds;
            progress = total <= 0 ? 0.0 : now.difference(t['Fajr']!).inSeconds / total;
            if (target!.difference(now).inMinutes < 15) note = rt('اقترب وقت الإفطار، فاغتنم ساعة الدعاء.', 'Iftar is near — a blessed time for dua.');
          } else if (today < list.length) {
            target = list[today]['Fajr'];
            label = rt('الوقت المتبقي لفجر الغد (نهاية السحور)', 'Time until tomorrow\'s Fajr (end of suhoor)');
            note = rt('تقبّل الله صيامك وقيامك.', 'May Allah accept your fast and prayers.');
          }
        }
        return RPage(title: title, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.location_on_rounded, size: 16, color: c.gold),
              const SizedBox(width: 4),
              Flexible(child: Text(Loc.label, textAlign: TextAlign.center, style: TextStyle(color: c.sub, fontSize: 12.5))),
            ]),
          ),
          if (target != null && label != null) _countdown(label, target.difference(now), progress: progress, note: note),
          if (inRange)
            RCard(
              highlight: true,
              child: Column(children: [
                Row(children: [
                  const RIconBadge(Icons.today_rounded, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(rt('اليوم ${arNum(today)} من رمضان', 'Day $today of Ramadan'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c.gold)),
                      Text(gDate(widget.season.date(today)), style: TextStyle(color: c.sub, fontSize: 12)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  _timeBox(c, Icons.restaurant_rounded, rt('انتهاء السحور', 'Suhoor ends'), list[today - 1]['Imsak']!),
                  _timeBox(c, Icons.wb_twilight_rounded, rt('الفجر', 'Fajr'), list[today - 1]['Fajr']!),
                  _timeBox(c, Icons.nights_stay_rounded, rt('الإفطار', 'Iftar'), list[today - 1]['Maghrib']!, strong: true),
                ]),
                const SizedBox(height: 10),
                Builder(builder: (_) {
                  final d = list[today - 1]['Maghrib']!.difference(list[today - 1]['Fajr']!);
                  return Text(rt('مدة الصيام: ${arNum(d.inHours)} ساعة و${arNum(d.inMinutes % 60)} دقيقة', 'Fasting length: ${d.inHours}h ${d.inMinutes % 60}m'), style: TextStyle(color: c.sub, fontSize: 12.5));
                }),
              ]),
            ),
          RCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
                  color: kGold.withValues(alpha: c.dark ? .14 : .18),
                  child: _cells([rt('رمضان', 'Day'), rt('التاريخ', 'Date'), rt('الإمساك', 'Imsak'), rt('الفجر', 'Fajr'), rt('المغرب', 'Maghrib')], bold: true, color: c.gold),
                ),
                for (var i = 0; i < list.length; i++)
                  Opacity(
                    opacity: today > 0 && i + 1 < today ? .55 : 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                      decoration: BoxDecoration(
                        color: today == i + 1 ? kGold.withValues(alpha: c.dark ? .20 : .24) : (i.isOdd ? c.track.withValues(alpha: .05) : null),
                        border: BorderDirectional(
                          top: BorderSide(color: c.border.withValues(alpha: .35)),
                          start: today == i + 1 ? const BorderSide(color: kGold, width: 3) : BorderSide.none,
                        ),
                      ),
                      child: _cells(
                        [
                          arNum(i + 1),
                          '${arNum(widget.season.date(i + 1).day)}/${arNum(widget.season.date(i + 1).month)}',
                          hm(list[i]['Imsak']!),
                          hm(list[i]['Fajr']!),
                          hm(list[i]['Maghrib']!),
                        ],
                        bold: today == i + 1,
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}


// ───────────────────────── إضافات رمضان ─────────────────────────

/// تخزين مستقل لإضافات رمضان حتى لا تتغير بنية السجلات القديمة.
