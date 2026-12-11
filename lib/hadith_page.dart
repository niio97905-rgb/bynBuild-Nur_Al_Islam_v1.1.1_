import 'dart:async';
import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:share_plus/share_plus.dart';
import 'services.dart';
import 'ui.dart';

class HadithTile extends StatelessWidget {
  final Map h;
  final String ed;
  final Map data;
  final bool compact;
  const HadithTile({super.key, required this.h, required this.ed, required this.data, this.compact = false});

  String get _src => HadithApi.editions[ed] ?? ed;

  String get _section {
    try {
      final s = data['metadata']['section']['${h['reference']['book']}'];
      return s == null ? '' : '$s'.trim();
    } catch (_) {
      return '';
    }
  }

  String get _grade {
    final g = h['grades'];
    if (g is List && g.isNotEmpty) {
      return g.map((e) => '${e['grade']}${('${e['name'] ?? ''}').isEmpty ? '' : ' (${e['name']})'}').join('، ');
    }
    if (ed == 'ara-bukhari' || ed == 'ara-muslim') return AppLocale.isEnglish ? 'Sahih (from the two Sahihs)' : 'صحيح (من الصحيحين)';
    return AppLocale.isEnglish ? 'Not stated in the source' : 'غير مذكورة في المصدر المحمّل';
  }

  @override
  Widget build(BuildContext context) {
    final text = '${h['text']}'.trim();
    final num = '${h['hadithnumber']}';
    final src = '$_src — حديث رقم ${arNum(num)}${_section.isEmpty ? '' : ' — $_section'}';
    final fid = 'h|$ed|$num';
    return Panel(
      onTap: compact
          ? () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (c) => ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * .8),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(text, style: const TextStyle(fontSize: 19, height: 1.9)),
                      SizedBox(height: 10),
                      Text(AppLocale.isEnglish ? 'Source: $src' : 'المصدر: $src', style: const TextStyle(color: Colors.grey)),
                      Text(AppLocale.isEnglish ? 'Grade: $_grade' : 'الدرجة: $_grade', style: const TextStyle(color: Colors.grey)),
                    ]),
                  ),
                ),
              )
          : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text,
            maxLines: compact ? 6 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: const TextStyle(fontSize: 18, height: 1.9)),
        SizedBox(height: 8),
        Text(AppLocale.isEnglish ? 'Source: $src' : 'المصدر: $src', style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Text(AppLocale.isEnglish ? 'Grade: $_grade' : 'الدرجة: $_grade', style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          IconButton(
              icon: Icon(Icons.share_rounded),
              onPressed: () => Share.share('$text\n[$src]\n${AppLocale.isEnglish ? 'Grade' : 'الدرجة'}: $_grade\n— تطبيق نور الإسلام')),
          ValueListenableBuilder<int>(
            valueListenable: Store.favTick,
            builder: (_, __, ___) => IconButton(
              icon: Icon(Store.isFav(fid) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: kGold),
              onPressed: () => Store.toggleFav(fid, text, src),
            ),
          ),
        ]),
      ]),
    );
  }
}

class DailyHadith extends StatelessWidget {
  final bool compact;
  const DailyHadith({super.key, this.compact = false});
  @override
  Widget build(BuildContext context) {
    return Async<List<dynamic>>(
      load: () async {
        final m = await HadithApi.load('ara-nawawi');
        final l = m['hadiths'] as List;
        return [l[dayNo() % l.length], m];
      },
      builder: (c, r) => HadithTile(h: r[0] as Map, ed: 'ara-nawawi', data: r[1] as Map, compact: compact),
    );
  }
}

class HadithPage extends StatelessWidget {
  const HadithPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('الحديث النبوي'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Text(AppLocale.tr('حديث اليوم'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 6),
        const DailyHadith(),
        SizedBox(height: 6),
        Text(AppLocale.tr('المكتبة (مصنّفة حسب الكتب والأبواب)'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 6),
        for (final e in HadithApi.editions.entries)
          Panel(
            padding: EdgeInsets.zero,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SectionsPage(ed: e.key))),
            child: ListTile(
              leading: Icon(Icons.menu_book_rounded, color: iconGreen(context)),
              title: Text(e.value),
              trailing: Icon(Icons.chevron_left_rounded),
            ),
          ),
        Padding(
          padding: EdgeInsets.all(8),
          child: Text(AppLocale.tr('أول فتح لكل مصدر يحتاج إنترنت (حجم الملف كبير)، ثم يعمل دون إنترنت.'),
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ),
      ]),
    );
  }
}

class SectionsPage extends StatelessWidget {
  final String ed;
  const SectionsPage({super.key, required this.ed});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(HadithApi.editions[ed] ?? ed)),
      body: Async<Map<String, dynamic>>(
        load: () => HadithApi.load(ed),
        builder: (c, d) {
          final secs = HadithApi.sections(d);
          if (secs.length <= 1) return HadithList(ed: ed, data: d, section: null);
          return ListView.builder(
            itemCount: secs.length,
            itemBuilder: (c, i) {
              final s = secs[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => Scaffold(
                                appBar: AppBar(title: Text(s.value, style: const TextStyle(fontSize: 16))),
                                body: HadithList(ed: ed, data: d, section: s.key),
                              ))),
                  child: Row(children: [
                    CircleAvatar(
                      backgroundColor: iconGreen(context).withValues(alpha: .10),
                      foregroundColor: iconGreen(context),
                      child: Text(arNum(s.key), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Text(s.value, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Icon(Icons.chevron_left_rounded, color: iconGreen(context)),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class HadithList extends StatefulWidget {
  final String ed;
  final Map<String, dynamic> data;
  final int? section;
  const HadithList({super.key, required this.ed, required this.data, required this.section});
  @override
  State<HadithList> createState() => _HadithListState();
}

class _HadithListState extends State<HadithList> {
  final _c = TextEditingController();
  Timer? _debounce;
  late List<int> _indices;

  @override
  void initState() {
    super.initState();
    _indices = HadithApi.search(widget.ed, '', section: widget.section, data: widget.data);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _query(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      final next = HadithApi.search(widget.ed, value, section: widget.section, data: widget.data);
      setState(() => _indices = next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.data['hadiths'] as List;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: TextField(
          controller: _c,
          onChanged: _query,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: AppLocale.tr('ابحث في نص الأحاديث…'),
            suffixIcon: _c.text.isEmpty ? null : IconButton(
              tooltip: AppLocale.tr('مسح البحث'),
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _c.clear();
                _debounce?.cancel();
                setState(() => _indices = HadithApi.search(widget.ed, '', section: widget.section, data: widget.data));
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      Expanded(
        child: _indices.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.search_off_rounded, size: 42, color: Colors.grey),
                    const SizedBox(height: 10),
                    Text(AppLocale.tr('لا توجد أحاديث مطابقة للبحث')),
                  ]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _indices.length,
                itemBuilder: (c, i) => HadithTile(h: all[_indices[i]] as Map, ed: widget.ed, data: widget.data),
              ),
      ),
    ]);
  }
}
