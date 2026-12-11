import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'locale.dart';
import 'ramadan.dart';
import 'services.dart';
import 'ui.dart';

class ProgressBackupPage extends StatefulWidget {
  const ProgressBackupPage({super.key});

  @override
  State<ProgressBackupPage> createState() => _ProgressBackupPageState();
}

class _ProgressBackupPageState extends State<ProgressBackupPage> {
  bool _busy = false;

  bool _isProgressKey(String key) =>
      key == 'dailyChallengeGoal' ||
      key.startsWith('dailyChallenge_') ||
      RegExp(r'^ram_\d{4}$').hasMatch(key) ||
      RegExp(r'^ram(Start|Days)_\d{4}$').hasMatch(key);

  Map<String, dynamic> _collect() {
    final values = <String, dynamic>{};
    for (final key in Store.p.getKeys()) {
      if (!_isProgressKey(key)) continue;
      final value = Store.p.get(key);
      if (value is String || value is int || value is double || value is bool || value is List<String>) {
        values[key] = value;
      }
    }
    return {
      'format': 'noor_islam_progress',
      'schema': 1,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'appVersion': '1.1.0',
      'data': values,
    };
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final json = const JsonEncoder.withIndent('  ').convert(_collect());
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/noor_islam_backup_${DateTime.now().millisecondsSinceEpoch}.json');
      await file.writeAsString(json, flush: true);
      await Share.shareXFiles([XFile(file.path, mimeType: 'application/json')],
          text: AppLocale.tr('نسخة احتياطية لتقدمك في نور الإسلام'));
      if (mounted) toast(context, AppLocale.tr('تم تجهيز ملف النسخة الاحتياطية'));
    } catch (e) {
      if (mounted) toast(context, '${AppLocale.tr('تعذر إنشاء النسخة الاحتياطية')}: ${errMsg(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppLocale.tr('استعادة التقدم')),
        content: Text(AppLocale.tr('سيتم استبدال السجلات التي تحمل المفاتيح نفسها في النسخة الاحتياطية. بقية بيانات التطبيق لن تتغير.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(AppLocale.tr('إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(AppLocale.tr('اختيار ملف'))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final bytes = picked.files.single.bytes;
      final path = picked.files.single.path;
      final raw = bytes != null ? utf8.decode(bytes) : (path != null ? await File(path).readAsString() : '');
      final decoded = jsonDecode(raw);
      if (decoded is! Map || decoded['format'] != 'noor_islam_progress' || decoded['schema'] != 1 || decoded['data'] is! Map) {
        throw const FormatException('Invalid backup format');
      }
      final data = decoded['data'] as Map;
      var restored = 0;
      for (final entry in data.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is! String || !_isProgressKey(key)) continue;
        bool ok = false;
        if (value is String) ok = await Store.p.setString(key, value);
        else if (value is int) ok = await Store.p.setInt(key, value);
        else if (value is double) ok = await Store.p.setDouble(key, value);
        else if (value is bool) ok = await Store.p.setBool(key, value);
        else if (value is List && value.every((e) => e is String)) {
          ok = await Store.p.setStringList(key, value.cast<String>());
        }
        if (ok) restored++;
      }
      if (!mounted) return;
      toast(context, AppLocale.isEnglish ? 'Restored $restored records' : 'تمت استعادة ${arNum(restored)} سجلًا');
    } catch (e) {
      if (mounted) toast(context, '${AppLocale.tr('تعذر استعادة الملف')}: ${errMsg(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocale.tr('النسخ الاحتياطي والاستعادة'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.cloud_sync_rounded, size: 34, color: kGold),
              const SizedBox(height: 10),
              Text(AppLocale.tr('احتفظ بإنجازاتك'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(AppLocale.tr('تتضمن النسخة تقدم تحدي اليوم، وسجلات ختمة رمضان والصيام، وإعدادات تواريخ رمضان. يتم حفظها في ملف JSON يمكنك نقله إلى جهاز آخر.'), style: const TextStyle(color: Colors.grey, height: 1.6)),
            ]),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.upload_rounded),
            label: Text(AppLocale.tr('تصدير نسخة احتياطية JSON')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore_rounded),
            label: Text(AppLocale.tr('استعادة من ملف JSON')),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        ]),
      );
}

class ProgressSharePage extends StatefulWidget {
  const ProgressSharePage({super.key});

  @override
  State<ProgressSharePage> createState() => _ProgressSharePageState();
}

class _ProgressSharePageState extends State<ProgressSharePage> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  int _challengeStreak() {
    bool complete(DateTime date) {
      final key = 'dailyChallenge_${date.year.toString().padLeft(4, '0')}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
      final raw = Store.p.getString(key);
      if (raw == null) return false;
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final pages = (m['pages'] as num?)?.toInt() ?? 0;
        final goal = (m['goal'] as num?)?.toInt() ?? 5;
        final prayers = (m['prayers'] as List? ?? []).toSet();
        return pages >= goal && ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'].every(prayers.contains);
      } catch (_) {
        return false;
      }
    }

    var date = DateTime.now();
    if (!complete(date)) date = DateTime(date.year, date.month, date.day - 1);
    var count = 0;
    for (var i = 0; i < 366 && complete(date); i++) {
      count++;
      date = DateTime(date.year, date.month, date.day - 1);
    }
    return count;
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Share card is not ready');
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) throw StateError('Image encoding failed');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/noor_achievement_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')], text: AppLocale.tr('إنجازاتي في نور الإسلام'));
    } catch (e) {
      if (mounted) toast(context, '${AppLocale.tr('تعذرت مشاركة الصورة')}: ${errMsg(e)}');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final year = HijriCalendar.fromDate(DateTime.now()).hYear;
    final season = Ramadan.season(year);
    final ramadan = RamadanData(year);
    final fast = ramadan.values('fast').where((d) => d >= 1 && d <= season.days).length;
    final juz = ramadan.values('juz').where((d) => d >= 1 && d <= 30).length;
    final streak = _challengeStreak();
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('مشاركة الإنجاز'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        RepaintBoundary(
          key: _cardKey,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF063E32), Color(0xFF087455), Color(0xFF102F29)]),
            ),
            child: Column(children: [
              const Icon(Icons.nightlight_round, color: Color(0xFFD6B56D), size: 42),
              const SizedBox(height: 10),
              const Text('نور الإسلام', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(AppLocale.tr('خطوات صغيرة وإنجازات مباركة'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 22),
              _ShareStat(icon: Icons.local_fire_department_rounded, value: arNum(streak), label: AppLocale.tr('أيام التحدي المتتالية')),
              const SizedBox(height: 12),
              _ShareStat(icon: Icons.menu_book_rounded, value: arNum(juz), label: AppLocale.tr('أجزاء الختمة المسجلة')),
              const SizedBox(height: 12),
              _ShareStat(icon: Icons.wb_sunny_rounded, value: arNum(fast), label: AppLocale.tr('أيام الصيام المسجلة')),
              const SizedBox(height: 20),
              const Divider(color: Colors.white24),
              Text('${DateTime.now().year}', style: const TextStyle(color: Color(0xFFD6B56D), fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(AppLocale.tr('تقبّل الله طاعتكم'), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _sharing ? null : _share,
          icon: const Icon(Icons.share_rounded),
          label: Text(_sharing ? AppLocale.tr('جارٍ تجهيز الصورة...') : AppLocale.tr('مشاركة الإنجاز كصورة')),
        ),
        const SizedBox(height: 8),
        Text(AppLocale.tr('تعرض الصورة السجلات المحفوظة على هذا الجهاز فقط.'), textAlign: TextAlign.center, style: TextStyle(color: c.onSurfaceVariant, fontSize: 12)),
      ]),
    );
  }
}

class _ShareStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _ShareStat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD6B56D).withValues(alpha: .35))),
        child: Row(children: [
          Icon(icon, color: const Color(0xFFD6B56D), size: 25),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
          Text(value, style: const TextStyle(color: Color(0xFFD6B56D), fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
      );
}
