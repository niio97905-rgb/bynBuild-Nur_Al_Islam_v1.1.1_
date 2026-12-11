import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:hijri/hijri_calendar.dart';
import 'services.dart';

const kGreen = Color(0xFF075B46);
const kGold = Color(0xFFD6B56D);
const kGreenLight = Color(0xFF65D6A5);
const kCanvas = Color(0xFFF4F7F3);
const kInk = Color(0xFF17251F);

/// أخضر الأيقونات: أفتح في الوضع الليلي ليبقى واضحًا.
Color iconGreen(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? kGreenLight : kGreen;

/// أيقونات Google Material (نمط Rounded موحّد) لأقسام التطبيق.
class AppIcons {
  static const quran = Icons.menu_book_rounded;
  static const azkar = Icons.auto_stories_rounded;
  static const prayer = Icons.schedule_rounded;
  static const qibla = Icons.explore_rounded;
  static const tasbeeh = Icons.toll_rounded;
  static const dua = Icons.volunteer_activism_rounded;
  static const mosque = Icons.mosque_rounded;
  static const settings = Icons.settings_rounded;
  static const notifications = Icons.notifications_rounded;
  static const favorite = Icons.favorite_rounded;
  static const search = Icons.search_rounded;
  static const profile = Icons.person_rounded;
}

List<String> get gMonths => AppLocale.isEnglish
    ? ['January','February','March','April','May','June','July','August','September','October','November','December']
    : ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر'];
List<String> get hMonths => AppLocale.isEnglish
    ? ['Muharram','Safar','Rabi al-Awwal','Rabi al-Thani','Jumada al-Ula','Jumada al-Akhirah','Rajab','Sha’ban','Ramadan','Shawwal','Dhul-Qadah','Dhul-Hijjah']
    : ['محرم','صفر','ربيع الأول','ربيع الآخر','جمادى الأولى','جمادى الآخرة','رجب','شعبان','رمضان','شوال','ذو القعدة','ذو الحجة'];
List<String> get weekdays => AppLocale.isEnglish
    ? ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday']
    : ['الاثنين','الثلاثاء','الأربعاء','الخميس','الجمعة','السبت','الأحد'];

String arNum(Object? n) {
  if (Store.western || AppLocale.isEnglish) return '$n';
  const d = '٠١٢٣٤٥٦٧٨٩';
  return '$n'.replaceAllMapped(RegExp(r'\d'), (m) => d[int.parse(m[0]!)]);
}

String gDate(DateTime d) => AppLocale.isEnglish
    ? '${weekdays[d.weekday - 1]}, ${gMonths[d.month - 1]} ${arNum(d.day)}, ${arNum(d.year)} CE'
    : '${weekdays[d.weekday - 1]}، ${arNum(d.day)} ${gMonths[d.month - 1]} ${arNum(d.year)} م';

String hDate(DateTime d, {int adj = 0}) {
  final h = HijriCalendar.fromDate(d.add(Duration(days: adj)));
  return AppLocale.isEnglish
      ? '${arNum(h.hDay)} ${hMonths[h.hMonth - 1]} ${arNum(h.hYear)} AH'
      : '${arNum(h.hDay)} ${hMonths[h.hMonth - 1]} ${arNum(h.hYear)} هـ';
}

String hm(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${arNum(h)}:${arNum(t.minute.toString().padLeft(2, '0'))} ${AppLocale.isEnglish ? (t.hour < 12 ? 'AM' : 'PM') : (t.hour < 12 ? 'ص' : 'م')}';
}

String dur(Duration d) {
  String p(int x) => arNum(x.toString().padLeft(2, '0'));
  final s = d.isNegative ? Duration.zero : d;
  return '${p(s.inHours)}:${p(s.inMinutes % 60)}:${p(s.inSeconds % 60)}';
}

int dayNo() {
  final n = DateTime.now();
  return DateTime.utc(n.year, n.month, n.day)
      .difference(DateTime.utc(2024, 1, 1)).inDays;
}

String errMsg(Object e) {
  if (e is FormatException || e is TypeError) {
    return AppLocale.tr('تعذّر قراءة البيانات. حاول تحديث الصفحة.');
  }
  if (e is TimeoutException) {
    return AppLocale.tr('انتهت مهلة الاتصال. تحقق من الإنترنت وحاول مجددًا.');
  }
  if (e is SocketException || e is HttpException) {
    return AppLocale.tr('تعذّر الاتصال بالإنترنت. تحقق من اتصالك وحاول مجددًا.');
  }
  return AppLocale.tr('حدث خطأ غير متوقع. حاول مرة أخرى.');
}

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class Panel extends StatefulWidget {
  final Widget child;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.gradient, this.onTap, this.padding = const EdgeInsets.all(14)});

  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState extends State<Panel> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(24);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? .985 : 1,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            color: widget.gradient == null ? (dark ? const Color(0xFF182720) : Colors.white) : null,
            borderRadius: r,
            border: Border.all(color: dark ? Colors.white.withValues(alpha: .055) : const Color(0xFFE5ECE6)),
            boxShadow: widget.gradient == null
                ? [BoxShadow(color: Colors.black.withValues(alpha: dark ? .10 : .035), blurRadius: 18, offset: const Offset(0, 7))]
                : [BoxShadow(color: kGreen.withValues(alpha: .16), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: r,
              splashColor: kGold.withValues(alpha: .16),
              highlightColor: kGold.withValues(alpha: .07),
              onTap: widget.onTap,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final String msg;
  final VoidCallback onRetry;
  const ErrorBox({super.key, required this.msg, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.wifi_off_rounded, size: 40, color: Colors.grey),
            SizedBox(height: 10),
            Text(msg, textAlign: TextAlign.center),
            SizedBox(height: 12),
            FilledButton.icon(onPressed: onRetry, icon: Icon(Icons.refresh_rounded), label: Text(AppLocale.tr('إعادة المحاولة'))),
          ]),
        ),
      );
}

class Async<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext c, T d) builder;
  /// غيّر هذه القيمة فقط عندما تريد إعادة التحميل؛ دالة load تُنشأ من جديد مع كل بناء فلا تصلح للمقارنة.
  final Object? reloadKey;
  const Async({super.key, required this.load, required this.builder, this.reloadKey});
  @override
  State<Async<T>> createState() => _AsyncState<T>();
}

class _AsyncState<T> extends State<Async<T>> {
  late Future<T> _f = widget.load();

  @override
  void didUpdateWidget(covariant Async<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) {
      _f = widget.load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            return ErrorBox(msg: errMsg(s.error!), onRetry: () => setState(() => _f = widget.load()));
          }
          return widget.builder(c, s.data as T);
        },
      );
}

/// يعيد بناء كل الواجهة (لتطبيق شكل الأرقام فورًا) دون فقد الحالة.
void rebuildApp() {
  void f(Element e) {
    e.markNeedsBuild();
    e.visitChildren(f);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(f);
}

Future<bool> askNotif(BuildContext c) async {
  final ok = await Notifs.ask();
  if (!ok && c.mounted) {
    toast(c, AppLocale.tr('لم يتم تفعيل الإشعارات. يمكنك السماح بها من إعدادات الجهاز.'));
  }
  return ok;
}
