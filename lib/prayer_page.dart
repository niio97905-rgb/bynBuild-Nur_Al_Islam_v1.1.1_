import 'dart:async';
import 'package:flutter/material.dart';
import 'locale.dart';
import 'services.dart';
import 'places.dart';
import 'ui.dart';
import 'qibla_page.dart';
import 'reminders_page.dart';

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});
  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  List<PrayerDay>? _days;
  String? _err;
  Timer? _t;
  DateTime _now = DateTime.now();
  final ValueNotifier<DateTime> _clock = ValueNotifier<DateTime>(DateTime.now());
  bool _locBusy = false;

  @override
  void initState() {
    super.initState();
    Store.prayerTick.addListener(_reload);
    _load();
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
    } catch (e) {
      if (mounted) setState(() => _err = errMsg(e));
    }
  }

  Future<void> _detect() async {
    if (_locBusy) return;
    setState(() => _locBusy = true);
    try {
      final r = await Loc.detect();
      if (!mounted) return;
      if (r != null) toast(context, r);
    } catch (_) {
      if (mounted) toast(context, AppLocale.tr('تعذّر تحديد الموقع. تحقق من أذونات الموقع وحاول مجددًا.'));
    } finally {
      if (mounted) setState(() => _locBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = _days == null ? null : Prayer.next(_days!, _now);
    final td = Prayer.todayDate();
    PrayerDay? today;
    for (final d in _days ?? <PrayerDay>[]) {
      if (d.date == td) today = d;
    }
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('مواقيت الصلاة'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppLocale.tr('اختيار الدولة والمدينة'), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButton<String>(
              isExpanded: true,
              value: locationCountries.any((c) => c.code == Loc.countryCode) ? Loc.countryCode : 'MA',
              items: [for (final c in locationCountries) DropdownMenuItem(value: c.code, child: Text(AppLocale.countryName(c.name)))],
              onChanged: (v) async {
                if (v == null) return;
                await Loc.selectCountry(v);
                if (mounted) setState(() => _days = null);
              },
            ),
            if (Loc.isGps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(AppLocale.tr('يُستخدم موقع GPS الحالي بدل المدينة المحددة.'), style: TextStyle(color: Theme.of(context).hintColor)),
              )
            else
              DropdownButton<String>(
                isExpanded: true,
                value: Loc.country.cities.any((c) => c.name == Loc.cityName) ? Loc.cityName : Loc.country.cities.first.name,
                items: [for (final c in Loc.country.cities) DropdownMenuItem(value: c.name, child: Text(AppLocale.cityName(c.name)))],
                onChanged: (v) async {
                  if (v == null) return;
                  await Loc.selectCity(v);
                  if (mounted) setState(() => _days = null);
                },
              ),
            Text(AppLocale.tr('يتم تحديث مواقيت الصلاة والإمساكية حسب الموقع المختار.'),
                style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
          ]),
        ),
        Panel(
          child: Row(children: [
            Icon(Icons.location_on_rounded, color: kGold),
            SizedBox(width: 8),
            Expanded(child: Text(Loc.label)),
            _locBusy
                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : FilledButton.tonal(onPressed: _detect, child: Text(AppLocale.tr('تحديد موقعي'))),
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
                Store.method = v;
              },
            ),
          ]),
        ),
        Panel(
          child: _days == null
              ? (_err != null
                  ? ErrorBox(msg: _err!, onRetry: _load)
                  : Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())))
              : Column(children: [
                  if (next != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft,
                            colors: [kGreen, Color(0xFF0D7957)]),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(children: [
                        Text(AppLocale.tr('الصلاة القادمة'), style: TextStyle(color: Colors.white70, fontSize: 13)),
                        SizedBox(height: 3),
                        ValueListenableBuilder<DateTime>(
                          valueListenable: _clock,
                          builder: (_, now, __) {
                            final liveNext = Prayer.next(_days!, now) ?? next;
                            return Column(children: [
                              Text(prayerNames[liveNext.key]!, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                              SizedBox(height: 5),
                              Text(dur(liveNext.value.difference(now)),
                                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kGold, letterSpacing: 1.2)),
                            ]);
                          },
                        ),
                        Text(AppLocale.tr('الوقت المتبقي'), style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 11)),
                      ]),
                    ),
                    SizedBox(height: 14),
                    Align(alignment: Alignment.centerRight,
                        child: Text(AppLocale.tr('مواقيت اليوم'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                    SizedBox(height: 4),
                  ],
                  if (today == null)
                    Text(AppLocale.tr('مواقيت اليوم غير متوفرة'))
                  else
                    for (final k in prayerNames.keys)
                      Container(
                        decoration: BoxDecoration(
                          color: next?.key == k && today?.t[k] == next?.value ? kGold.withValues(alpha: .18) : null,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          dense: true,
                          title: Text(prayerNames[k]!, style: const TextStyle(fontSize: 17)),
                          trailing: Text(today.t[k] == null ? '—' : hm(today.t[k]!),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        ),
                      ),
                ]),
        ),
        const RemindersTile(),
        Panel(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaPage())),
          child: Row(children: [
            const Icon(AppIcons.qibla, color: kGold),
            const SizedBox(width: 10),
            Expanded(child: Text(AppLocale.tr('اتجاه القبلة'), style: const TextStyle(fontWeight: FontWeight.bold))),
            const Icon(Icons.chevron_left_rounded),
          ]),
        ),
      ]),
    );
  }
}
