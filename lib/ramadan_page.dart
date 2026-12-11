import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'dev.dart';
import 'locale.dart';
import 'ramadan.dart';
import 'ramadan_features.dart';
import 'ramadan_ui.dart';
import 'services.dart';
import 'ui.dart';

/// هلال ونجوم متلألئة وفوانيس تتأرجح بلطف، مرسومة بالكود.
class _HeroPainter extends CustomPainter {
  final Animation<double> t;
  _HeroPainter(this.t) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final pattern = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = kGold.withValues(alpha: .09);
    for (final o in [Offset(size.width * .5, size.height + 6), Offset(size.width * .12, size.height * .86), Offset(size.width * .88, size.height * .9)]) {
      canvas.drawPath(rStar8(o, 46), pattern);
      canvas.drawPath(rStar8(o, 30), pattern);
    }

    final gold = Paint()..color = kGold.withValues(alpha: .85);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: const Offset(40, 38), radius: 18)),
      Path()..addOval(Rect.fromCircle(center: const Offset(49, 32), radius: 16)),
    );
    canvas.drawPath(crescent, gold);

    final random = math.Random(9);
    for (var i = 0; i < 22; i++) {
      final p = Offset(random.nextDouble() * size.width, random.nextDouble() * size.height * .55);
      final phase = random.nextDouble();
      final tw = .35 + .65 * (.5 + .5 * math.sin((t.value + phase) * math.pi * 2));
      canvas.drawCircle(p, .8 + random.nextDouble() * 1.2, Paint()..color = kGold.withValues(alpha: tw));
    }

    final sway = math.sin(t.value * math.pi * 2) * .05;
    var k = 0;
    for (final lamp in [Offset(size.width - 28, 30), Offset(size.width - 58, 18)]) {
      canvas.save();
      canvas.translate(lamp.dx, 0);
      canvas.rotate(k.isEven ? sway : -sway);
      final line = Paint()
        ..color = kGold.withValues(alpha: .8)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset.zero, Offset(0, lamp.dy), line);
      canvas.drawCircle(Offset(0, lamp.dy + 10), 16, Paint()..color = kGold.withValues(alpha: .10));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-7, lamp.dy, 14, 20), const Radius.circular(6)), gold);
      canvas.restore();
      k++;
    }
  }

  @override
  bool shouldRepaint(covariant _HeroPainter old) => false;
}

class _Hero extends StatefulWidget {
  const _Hero();
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  Widget _unit(int value, String label) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kGold.withValues(alpha: .3)),
          ),
          child: Column(children: [
            FittedBox(
              child: Text(
                arNum(value.toString().padLeft(2, '0')),
                style: const TextStyle(color: kGold, fontSize: 28, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final season = Ramadan.currentOrNext(now);
    final active = Ramadan.isActive(season, now);
    final left = season.start.difference(now);
    final safe = left.isNegative ? Duration.zero : left;
    const white = TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700);
    final Widget body;
    if (active) {
      final day = season.dayOf(now).clamp(1, season.days).toInt();
      body = Column(children: [
        Text(rt('رمضان مبارك', 'Ramadan Mubarak'),
            textAlign: TextAlign.center, style: const TextStyle(color: kGold, fontSize: 30, fontWeight: FontWeight.w900, height: 1.2)),
        const SizedBox(height: 6),
        Text(rt('اليوم ${arNum(day)} من رمضان ${arNum(season.year)} هـ', 'Day $day of Ramadan ${season.year} AH'),
            textAlign: TextAlign.center, style: white),
        const SizedBox(height: 16),
        RBar(value: day / season.days, height: 7),
        const SizedBox(height: 8),
        Text(rt('${arNum(day)} / ${arNum(season.days)}', '$day / ${season.days}'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);
    } else {
      body = Column(children: [
        Text(rt('الوقت المتبقي لحلول رمضان', 'Time left until Ramadan'), textAlign: TextAlign.center, style: white),
        const SizedBox(height: 14),
        Row(children: [
          _unit(safe.inDays, rt('يوم', 'Days')),
          _unit(safe.inHours % 24, rt('ساعة', 'Hours')),
          _unit(safe.inMinutes % 60, rt('دقيقة', 'Min')),
          _unit(safe.inSeconds % 60, rt('ثانية', 'Sec')),
        ]),
        const SizedBox(height: 12),
        Text('${gDate(season.start)}${season.manual ? rt(' (ضبط يدوي)', ' (manual)') : rt(' (تقديري)', ' (estimated)')}',
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kRamadanDeep, kRamadanMid, kGreen]),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: kGold.withValues(alpha: .55)),
        boxShadow: [BoxShadow(color: kGreen.withValues(alpha: .30), blurRadius: 26, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: CustomPaint(
          painter: _HeroPainter(_c),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 58, 16, 22),
            child: SizedBox(width: double.infinity, child: AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: KeyedSubtree(key: ValueKey(active), child: body))),
          ),
        ),
      ),
    );
  }
}

class _StarMark extends CustomPainter {
  final Color color;
  _StarMark(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      rStar8(Offset(size.width, size.height), 44),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _StarMark old) => old.color != color;
}

class _Tile extends StatefulWidget {
  final RamadanFeature feature;
  final bool locked;
  final VoidCallback onTap;
  const _Tile({required this.feature, required this.locked, required this.onTap});
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.locked;
    final r = BorderRadius.circular(24);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? .96 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: locked ? const [Color(0xFF0A2F25), Color(0xFF082219)] : const [Color(0xFF0E4A3A), Color(0xFF07281F)],
            ),
            borderRadius: r,
            border: Border.all(color: kGold.withValues(alpha: locked ? .25 : .65)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: ClipRRect(
            borderRadius: r,
            child: CustomPaint(
              painter: _StarMark(kGold.withValues(alpha: .10)),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: r,
                  splashColor: kGold.withValues(alpha: .2),
                  highlightColor: kGold.withValues(alpha: .08),
                  onTap: widget.onTap,
                  child: Stack(children: [
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: kGold.withValues(alpha: locked ? .06 : .14),
                              border: Border.all(color: kGold.withValues(alpha: locked ? .2 : .5)),
                            ),
                            child: Icon(widget.feature.icon, size: 27, color: locked ? Colors.white38 : kGold),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.feature.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: locked ? Colors.white60 : Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.3),
                          ),
                        ]),
                      ),
                    ),
                    if (locked) const PositionedDirectional(top: 10, end: 10, child: Icon(Icons.lock_rounded, size: 16, color: kGold)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _grid(BuildContext context, RamadanSeason season, {required bool locked, bool readOnly = false}) {
  final features = [for (final f in ramadanFeatures) if (!readOnly || f.inArchive) f];
  return LayoutBuilder(
    builder: (context, box) => GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: box.maxWidth > 520 ? 3 : 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 142,
      ),
      itemBuilder: (_, i) {
        final f = features[i];
        return _Tile(
          feature: f,
          locked: locked,
          onTap: () {
            if (locked) {
              toast(context, rt('تُفتح هذه الميزة تلقائيًا عند حلول رمضان', 'This feature unlocks automatically when Ramadan begins'));
            } else {
              Navigator.push(context, rRoute(f.page(season, readOnly)));
            }
          },
        );
      },
    ),
  );
}

class RamadanPage extends StatefulWidget {
  const RamadanPage({super.key});
  @override
  State<RamadanPage> createState() => _RamadanPageState();
}

class _RamadanPageState extends State<RamadanPage> {
  Timer? _timer;
  late bool _active = _isActive();
  late int _day = _today();

  bool _isActive() {
    final now = DateTime.now();
    return Ramadan.isActive(Ramadan.currentOrNext(now), now);
  }

  int _today() {
    final now = DateTime.now();
    return Ramadan.currentOrNext(now).dayOf(now);
  }

  @override
  void initState() {
    super.initState();
    // الحالة تُحسب من تاريخ الجهاز، فيُفتح القسم تلقائيًا عند حلول رمضان.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final a = _isActive();
      final d = _today();
      if (mounted && (a != _active || d != _day)) {
        setState(() {
          _active = a;
          _day = d;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final now = DateTime.now();
    final season = Ramadan.currentOrNext(now);
    final active = Ramadan.isActive(season, now);
    final archive = Ramadan.archive(now);
    // المطور يرى أرشيف العام السابق حتى دون سجلات
    if (kDevMode && !archive.contains(season.year - 1)) archive.add(season.year - 1);
    return RPage(
      title: rt('قسم رمضان', 'Ramadan'),
      actions: [
        IconButton(
          tooltip: rt('ضبط تاريخ رمضان', 'Adjust Ramadan dates'),
          icon: const Icon(Icons.edit_calendar_rounded),
          onPressed: () => Navigator.push(context, rRoute(const RamadanDatePage())),
        ),
      ],
      children: [
        const _Hero(),
        if (kDevMode && !kDevBuild)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.orange.withValues(alpha: .5)),
            ),
            child: Text(rt('نسخة المطور: كل الميزات مفتوحة', 'Developer build: everything is unlocked'),
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
          ),
        RSection(rt('ميزات رمضان', 'Ramadan features')),
        _grid(context, season, locked: !active && !kDevMode),
        const SizedBox(height: 14),
        RSection(rt('أرشيف رمضان', 'Ramadan archive')),
        if (archive.isEmpty)
          RCard(
            child: Row(children: [
              const RIconBadge(Icons.inventory_2_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text(rt('بعد انتهاء رمضان تظهر سجلاتك هنا.', 'Your records appear here after Ramadan ends.'), style: TextStyle(color: c.sub, height: 1.5))),
            ]),
          ),
        for (final year in archive)
          RCard(
            onTap: () => Navigator.push(context, rRoute(RamadanArchivePage(year: year))),
            child: Row(children: [
              const RIconBadge(Icons.inventory_2_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text(rt('رمضان ${arNum(year)} هـ', 'Ramadan $year AH'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: c.gold),
            ]),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final int value;
  final String label;
  const _Stat(this.icon, this.value, this.label);
  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
        ),
        child: Column(children: [
          Icon(icon, color: c.gold, size: 24),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Text(arNum(v.round()), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: c.gold)),
          ),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 11.5, color: c.sub, height: 1.3)),
        ]),
      ),
    );
  }
}

class RamadanArchivePage extends StatelessWidget {
  final int year;
  const RamadanArchivePage({super.key, required this.year});
  @override
  Widget build(BuildContext context) {
    final data = RamadanData(year);
    return RPage(
      title: rt('أرشيف رمضان ${arNum(year)}', 'Ramadan $year archive'),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            _Stat(Icons.check_circle_rounded, data.values('fast').length, rt('أيام الصيام', 'Days fasted')),
            _Stat(Icons.nights_stay_rounded, data.values('night').length, rt('ليالي القيام', 'Nights of Qiyam')),
            _Stat(Icons.menu_book_rounded, data.values('juz').length, rt('الأجزاء المقروءة', 'Juz read')),
          ]),
        ),
        _grid(context, Ramadan.season(year), locked: false, readOnly: true),
      ],
    );
  }
}

class RamadanDatePage extends StatefulWidget {
  const RamadanDatePage({super.key});
  @override
  State<RamadanDatePage> createState() => _RamadanDatePageState();
}

class _RamadanDatePageState extends State<RamadanDatePage> {
  Future<void> _save(RamadanSeason s, DateTime start, int days) async {
    await Ramadan.save(s.year, start, days);
    await Notifs.clearRamadanSchedule();
    if (mounted) {
      setState(() {});
      toast(context, AppLocale.tr('تم تغيير تاريخ رمضان. أُلغيت تنبيهات السحور والإفطار؛ افتح الإمساكية لإعادة جدولتها.'));
    }
  }

  Widget _row(BuildContext context, {required IconData icon, required String title, required Widget trailing, String? subtitle, VoidCallback? onTap}) {
    final c = RC.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          RIconBadge(icon, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle, style: TextStyle(color: c.sub, fontSize: 12.5))),
            ]),
          ),
          trailing,
        ]),
      ),
    );
  }

  Widget _chip(BuildContext context, int days, int value, RamadanSeason season) {
    final c = RC.of(context);
    final sel = days == value;
    return GestureDetector(
      onTap: () => _save(season, season.start, value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsetsDirectional.only(start: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: sel ? kGold : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? kGold : c.border),
        ),
        child: Text(arNum(value), style: TextStyle(fontWeight: FontWeight.w900, color: sel ? kRamadanDeep : c.text)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final season = Ramadan.currentOrNext(DateTime.now());
    final auto = Ramadan.computed(season.year).start;
    final first = DateTime(auto.year, auto.month, auto.day - 3);
    final last = DateTime(auto.year, auto.month, auto.day + 3);
    final days = season.days == 29 ? 29 : 30;
    return RPage(
      title: rt('تاريخ رمضان', 'Ramadan dates'),
      children: [
        RCard(
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
          child: Row(children: [
            const RIconBadge(Icons.nightlight_round),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                rt('رمضان ${arNum(season.year)} هـ — حسب تقويم أم القرى. عدّل التاريخ وفق إعلان الرؤية في بلدك.',
                    'Ramadan ${season.year} AH, based on Umm al-Qura. Adjust it to your country\'s moon-sighting announcement.'),
                style: const TextStyle(color: Colors.white, height: 1.6, fontSize: 13.5),
              ),
            ),
          ]),
        ),
        RCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(children: [
            _row(
              context,
              icon: Icons.event_rounded,
              title: rt('أول يوم من رمضان', 'First day of Ramadan'),
              subtitle: gDate(season.start),
              trailing: Icon(Icons.edit_rounded, size: 18, color: c.gold),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  firstDate: first,
                  lastDate: last,
                  initialDate: season.start.isBefore(first) || season.start.isAfter(last) ? auto : season.start,
                );
                if (picked != null) await _save(season, picked, season.days);
              },
            ),
            const Divider(height: 1),
            _row(
              context,
              icon: Icons.calendar_view_month_rounded,
              title: rt('عدد أيام الشهر', 'Month length'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [for (final d in const [29, 30]) _chip(context, days, d, season)]),
            ),
            const Divider(height: 1),
            _row(
              context,
              icon: Icons.flag_rounded,
              title: rt('أول أيام العيد', 'First day of Eid'),
              subtitle: gDate(season.end),
              trailing: const SizedBox.shrink(),
            ),
          ]),
        ),
        if (season.manual)
          RGhostButton(
            icon: Icons.restart_alt_rounded,
            label: rt('العودة للحساب التلقائي', 'Back to automatic'),
            onTap: () async {
              await Ramadan.reset(season.year);
              await Notifs.clearRamadanSchedule();
              if (mounted) {
                setState(() {});
                toast(context, AppLocale.tr('أُعيد التقويم التلقائي وأُلغيت جدولة تنبيهات السحور والإفطار.'));
              }
            },
          ),
      ],
    );
  }
}
