import 'package:flutter/material.dart';
import 'locale.dart';
import 'reminders.dart';
import 'services.dart';
import 'ui.dart';
import 'dev.dart';

String _t(String ar, String en) => AppLocale.isEnglish ? en : ar;

/// بطاقة تفتح صفحة التذكيرات.
class RemindersTile extends StatelessWidget {
  const RemindersTile({super.key});
  @override
  Widget build(BuildContext context) => Panel(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage())),
        child: Row(children: [
          const Icon(Icons.alarm_rounded, color: kGold),
          const SizedBox(width: 10),
          Expanded(child: Text(AppLocale.tr('التذكيرات الذكية'), style: const TextStyle(fontWeight: FontWeight.bold))),
          const Icon(Icons.chevron_left_rounded),
        ]),
      );
}

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  Future<void> _apply(Future<void> Function() change) async {
    await change();
    if (mounted) setState(() {});
    await Notifs.refresh();
  }

  Future<void> _toggle(bool v, Future<void> Function(bool) save) async {
    if (v && !await askNotif(context)) return;
    if (!mounted) return;
    await _apply(() => save(v));
  }

  Future<void> _pickTime(String id) async {
    final m = Reminders.time(id) ?? (id == 'morning' ? 6 * 60 : 17 * 60);
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t != null && mounted) await _apply(() => Reminders.setTime(id, t.hour * 60 + t.minute));
  }

  Future<void> _pickRamadanTime(String id) async {
    final current = id == 'suhoor' ? Reminders.ramadanSuhoorTime : Reminders.ramadanIftarTime;
    final fallback = id == 'suhoor' ? 3 * 60 + 30 : 18 * 60;
    final m = current ?? fallback;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t != null && mounted) {
      await _apply(() => id == 'suhoor'
          ? Reminders.setRamadanSuhoorTime(t.hour * 60 + t.minute)
          : Reminders.setRamadanIftarTime(t.hour * 60 + t.minute));
    }
  }

  String _ramadanTimeLabel(String id) {
    final m = id == 'suhoor' ? Reminders.ramadanSuhoorTime : Reminders.ramadanIftarTime;
    if (m == null) return id == 'suhoor'
        ? _t('تلقائي: قبل الإمساك بـ30 دقيقة', 'Automatic: 30 min before imsak')
        : _t('تلقائي: عند المغرب', 'Automatic: at Maghrib');
    return hm(DateTime(2024, 1, 1, m ~/ 60, m % 60));
  }

  Widget _ramadanReminder(String id, IconData icon) {
    final suhoor = id == 'suhoor';
    final enabled = suhoor ? Reminders.ramadanSuhoor : Reminders.ramadanIftar;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(children: [
        SwitchListTile(
          secondary: Icon(icon, color: kGold),
          title: Text(suhoor ? _t('تذكير السحور', 'Suhoor reminder') : _t('تذكير الإفطار', 'Iftar reminder'), style: const TextStyle(fontWeight: FontWeight.bold)),
          value: enabled,
          onChanged: (v) => _toggle(v, (x) => suhoor ? Reminders.setRamadanSuhoor(x) : Reminders.setRamadanIftar(x)),
        ),
        if (enabled) ListTile(
          leading: const Icon(Icons.schedule_rounded),
          title: Text(_ramadanTimeLabel(id)),
          subtitle: Text(_t('اضغط لتحديد وقت مخصص أو استخدم الإمساكية تلقائيًا', 'Tap to set a custom time or use the timetable automatically')) ,
          onTap: () => _pickRamadanTime(id),
          trailing: (suhoor ? Reminders.ramadanSuhoorTime : Reminders.ramadanIftarTime) != null
              ? TextButton(onPressed: () => _apply(() => suhoor ? Reminders.setRamadanSuhoorTime(null) : Reminders.setRamadanIftarTime(null)), child: Text(_t('تلقائي', 'Auto')))
              : null,
        ),
      ]),
    );
  }

  String _timeLabel(String id) {
    final m = Reminders.time(id);
    if (m == null) {
      return id == 'morning'
          ? _t('تلقائي: بعد الفجر بنصف ساعة', 'Automatic: 30 min after Fajr')
          : _t('تلقائي: بعد العصر بنصف ساعة', 'Automatic: 30 min after Asr');
    }
    return hm(DateTime(2024, 1, 1, m ~/ 60, m % 60));
  }

  Widget _reminder(String id, IconData icon) {
    final azkar = id == 'morning' || id == 'evening';
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(children: [
        SwitchListTile(
          secondary: Icon(icon, color: kGold),
          title: Text(Reminders.title(id), style: const TextStyle(fontWeight: FontWeight.bold)),
          value: Reminders.on(id),
          onChanged: (v) => _toggle(v, (x) => Reminders.setOn(id, x)),
        ),
        if (Reminders.on(id))
          ListTile(
            leading: const Icon(Icons.schedule_rounded),
            title: Text(_timeLabel(id)),
            subtitle: Text(_t('اضغط لتغيير الوقت', 'Tap to change the time')),
            onTap: () => _pickTime(id),
            trailing: azkar && Reminders.time(id) != null
                ? TextButton(
                    onPressed: () => _apply(() => Reminders.setTime(id, null)),
                    child: Text(_t('تلقائي', 'Auto')),
                  )
                : null,
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('التذكيرات الذكية'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            SwitchListTile(
              secondary: const Icon(Icons.mosque_rounded, color: kGold),
              title: Text(AppLocale.tr('تنبيه عند دخول وقت الصلاة'), style: const TextStyle(fontWeight: FontWeight.bold)),
              value: Store.nPrayer,
              onChanged: (v) => _toggle(v, (x) async => Store.nPrayer = x),
            ),
            if (Store.nPrayer) ...[
              for (final k in prayerOrder)
                SwitchListTile(
                  dense: true,
                  title: Text(prayerNames[k]!),
                  value: Reminders.prayer(k),
                  onChanged: (v) => _toggle(v, (x) => Reminders.setPrayer(k, x)),
                ),
              ListTile(
                title: Text(_t('وقت التنبيه', 'Alert time')),
                trailing: DropdownButton<int>(
                  value: const [0, 5, 10, 15, 30].contains(Reminders.offset) ? Reminders.offset : 0,
                  items: [
                    for (final m in const [0, 5, 10, 15, 30])
                      DropdownMenuItem(
                        value: m,
                        child: Text(m == 0 ? _t('عند الأذان', 'On time') : _t('قبل ${arNum(m)} دقيقة', '$m min before')),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) _apply(() async => Reminders.offset = v);
                  },
                ),
              ),
              if (kAdhan)
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_rounded, color: kGold),
                  title: Text(_t('تشغيل صوت الأذان', 'Play adhan sound')),
                  subtitle: Text(_t('يعمل عند اختيار «عند الأذان»', 'Works when alert time is “On time”')),
                  value: Store.adhan,
                  onChanged: (v) => _toggle(v, (x) async => Store.adhan = x),
                ),
            ],
          ]),
        ),
        _reminder('morning', Icons.wb_sunny_rounded),
        _reminder('evening', Icons.nights_stay_rounded),
        _reminder('quran', Icons.menu_book_rounded),
        _reminder('wird', Icons.flag_rounded),
        _reminder('tasks', Icons.checklist_rounded),
        const SizedBox(height: 8),
        Text(_t('تذكيرات رمضان', 'Ramadan reminders'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        _ramadanReminder('suhoor', Icons.restaurant_rounded),
        _ramadanReminder('iftar', Icons.nights_stay_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(_t('افتح الإمساكية مرة واحدة بعد ضبط موقعك لتحميل أوقات السحور والإفطار وجدولتها محليًا.', 'Open the Imsakiyah once after setting your location to load and schedule local suhoor and iftar times.'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ),
        Text(
          _t('التذكيرات محلية وتعمل دون إنترنت. تنبيهات الصلاة تُجدول لثمانية أيام تقريبًا، والأوقات المحددة لثلاثين يومًا، فافتح التطبيق من حين لآخر لتجديدها.',
              'Reminders are local and work offline. Prayer alerts are scheduled about 8 days ahead and fixed times 30 days ahead, so open the app now and then to renew them.'),
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ]),
    );
  }
}
