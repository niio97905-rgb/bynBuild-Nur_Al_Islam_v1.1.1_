import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'services.dart';
import 'ui.dart';

Future<void> openAzkar(BuildContext context, String keyword) async {
  try {
    final cats = await Azkar.cats();
    final m = cats.where((c) => '${c['TITLE']}'.contains(keyword)).toList();
    if (!context.mounted) return;
    if (m.isEmpty) {
      toast(context, AppLocale.tr('القسم غير متوفر حاليًا'));
      return;
    }
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AzkarReader(id: int.parse('${m.first['ID']}'), title: AppLocale.tr('${m.first['TITLE']}'))));
  } catch (e) {
    if (context.mounted) toast(context, errMsg(e));
  }
}

class AzkarPage extends StatelessWidget {
  const AzkarPage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocale.tr('الأذكار والأدعية')),
          bottom: TabBar(
            indicatorColor: kGold,
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
            tabs: [Tab(text: AppLocale.tr('الأذكار')), Tab(text: AppLocale.tr('السبحة')), Tab(text: AppLocale.tr('المفضلة'))],
          ),
        ),
        body: TabBarView(children: [AzkarList(), TasbeehTab(), FavsTab()]),
      ),
    );
  }
}

class AzkarList extends StatefulWidget {
  const AzkarList({super.key});
  @override
  State<AzkarList> createState() => _AzkarListState();
}

class _AzkarListState extends State<AzkarList> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static const quick = {
    'الصباح والمساء': 'الصباح',
    'النوم': 'أذكار النوم',
    'الاستيقاظ': 'الاستيقاظ',
    'بعد الصلاة': 'بعد السلام',
    'أدعية قرآنية': 'قرآنية',
  };

  @override
  Widget build(BuildContext context) {
    return Async<List<Map<String, dynamic>>>(
      load: Azkar.cats,
      builder: (ctx, cats) {
        final q = _c.text.trim();
        final list = q.isEmpty ? cats : cats.where((e) => '${e['TITLE']}'.contains(q)).toList();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: TextField(
              controller: _c,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: AppLocale.tr('ابحث في الأذكار والأدعية…'),
                suffixIcon: _c.text.isEmpty ? null : IconButton(tooltip: AppLocale.tr('مسح البحث'), icon: Icon(Icons.close_rounded), onPressed: () { _c.clear(); setState(() {}); }),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (final e in quick.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                    child: ActionChip(
                      label: Text(AppLocale.tr(e.key)),
                      onPressed: () {
                        _c.text = e.value;
                        setState(() {});
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.search_off_rounded, size: 42, color: Colors.grey),
                        SizedBox(height: 10),
                        Text(AppLocale.tr('لا توجد أذكار مطابقة للبحث')),
                      ]),
                    ),
                  )
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (c, i) {
                      final e = list[i];
                      return Panel(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => AzkarReader(id: int.parse('${e['ID']}'), title: AppLocale.tr('${e['TITLE']}')))),
                        child: Row(children: [
                          CircleAvatar(
                            backgroundColor: iconGreen(context).withValues(alpha: .10),
                            foregroundColor: iconGreen(context),
                            child: Icon(Icons.auto_awesome_rounded, size: 20),
                          ),
                          SizedBox(width: 12),
                          Expanded(child: Text('${e['TITLE']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
                          Icon(Icons.chevron_left_rounded, color: iconGreen(context)),
                        ]),
                      );
                    },
                  ),
          ),
        ]);
      },
    );
  }
}

class AzkarReader extends StatelessWidget {
  final int id;
  final String title;
  const AzkarReader({super.key, required this.id, required this.title});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontSize: 16))),
      body: Async<List<Map<String, dynamic>>>(
        load: () => Azkar.items(id),
        builder: (c, items) => ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          itemBuilder: (c, i) => _ZikrCard(z: items[i], src: title),
        ),
      ),
    );
  }
}

class _ZikrCard extends StatefulWidget {
  final Map<String, dynamic> z;
  final String src;
  const _ZikrCard({required this.z, required this.src});
  @override
  State<_ZikrCard> createState() => _ZikrCardState();
}

class _ZikrCardState extends State<_ZikrCard> with AutomaticKeepAliveClientMixin<_ZikrCard> {
  late final int _rep = (int.tryParse('${widget.z['REPEAT']}') ?? 1).clamp(1, 1000);
  late int _left = _rep;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final text = '${widget.z['ARABIC_TEXT'] ?? ''}'.replaceAll(r'\n', '\n').trim();
    final fid = 'z|${widget.src}|${widget.z['ID']}';
    return Panel(
      child: Column(children: [
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.9)),
        SizedBox(height: 8),
        Row(children: [
          FilledButton.tonal(
            onPressed: _left > 0
                ? () {
                    HapticFeedback.selectionClick();
                    setState(() => _left--);
                  }
                : null,
            child: Text(_left > 0 ? '${AppLocale.isEnglish ? 'Repeat' : 'التكرار'}: ${arNum(_left)} / ${arNum(_rep)}' : (AppLocale.isEnglish ? 'Done ✓' : 'تم ✓')),
          ),
          const Spacer(),
          IconButton(
            tooltip: AppLocale.tr('مشاركة'),
            icon: Icon(Icons.share_rounded),
            onPressed: () => Share.share('$text\n[${widget.src}]\n— تطبيق نور الإسلام'),
          ),
          ValueListenableBuilder<int>(
            valueListenable: Store.favTick,
            builder: (_, __, ___) => IconButton(
              tooltip: AppLocale.tr('مفضلة'),
              icon: Icon(Store.isFav(fid) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: kGold),
              onPressed: () => Store.toggleFav(fid, text, widget.src),
            ),
          ),
        ]),
      ]),
    );
  }
}

class FavsTab extends StatelessWidget {
  const FavsTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Store.favTick,
      builder: (_, __, ___) {
        final l = Store.favs;
        if (l.isEmpty) return Center(child: Text(AppLocale.tr('لم تضف شيئًا إلى المفضلة بعد')));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: l.length,
          itemBuilder: (c, i) {
            final f = l[i];
            return Panel(
              child: Column(children: [
                Text('${f['text']}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.9)),
                Row(children: [
                  Expanded(child: Text('${f['src']}', style: const TextStyle(color: Colors.grey, fontSize: 12))),
                  IconButton(
                      icon: Icon(Icons.share_rounded),
                      onPressed: () => Share.share('${f['text']}\n[${f['src']}]\n— تطبيق نور الإسلام')),
                  IconButton(
                      icon: Icon(Icons.delete_outline_rounded),
                      onPressed: () => Store.toggleFav('${f['id']}', '${f['text']}', '${f['src']}')),
                ]),
              ]),
            );
          },
        );
      },
    );
  }
}

class TasbeehPage extends StatelessWidget {
  const TasbeehPage({super.key});
  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(AppLocale.tr('السبحة الإلكترونية'))), body: const TasbeehTab());
}

class TasbeehTab extends StatefulWidget {
  const TasbeehTab({super.key});
  @override
  State<TasbeehTab> createState() => _TasbeehTabState();
}

class _TasbeehTabState extends State<TasbeehTab> {
  static const phrases = [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'أَسْتَغْفِرُ اللَّهَ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
  ];
  int _i = Store.p.getInt('tp') ?? 0;
  int _target = Store.p.getInt('tt') ?? 33;
  int get _n => Store.p.getInt('tc$_i') ?? 0;
  int get _rounds => Store.p.getInt('tr$_i') ?? 0;
  String get _dk => 'td${dayNo()}';

  void _tap() {
    final n = _n + 1;
    Store.p.setInt('tc$_i', n);
    if (_target > 0 && n % _target == 0) {
      Store.p.setInt('tr$_i', _rounds + 1);
    }
    Store.p.setInt(_dk, (Store.p.getInt(_dk) ?? 0) + 1);
    if (_target > 0 && n % _target == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    setState(() {});
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(AppLocale.tr('إعادة ضبط العداد؟')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(AppLocale.tr('إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(AppLocale.tr('نعم'))),
        ],
      ),
    );
    if (ok == true) {
      await Store.p.setInt('tc$_i', 0);
      await Store.p.setInt('tr$_i', 0);
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    final prog = _target > 0 ? (n > 0 && n % _target == 0 ? 1.0 : (n % _target) / _target) : 0.0;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
          for (var i = 0; i < phrases.length; i++)
            ChoiceChip(
              label: Text(phrases[i]),
              selected: _i == i,
              onSelected: (_) {
                Store.p.setInt('tp', i);
                setState(() => _i = i);
              },
            ),
        ]),
        SizedBox(height: 24),
        Text(phrases[_i], style: const TextStyle(fontSize: 26, color: kGold, fontWeight: FontWeight.bold)),
        SizedBox(height: 16),
        GestureDetector(
          onTap: _tap,
          child: SizedBox(
            width: 230,
            height: 230,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 230,
                height: 230,
                child: CircularProgressIndicator(value: prog, strokeWidth: 10, color: kGold, backgroundColor: kGreen.withValues(alpha: .2)),
              ),
              Container(
                width: 190,
                height: 190,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: kGreen),
                alignment: Alignment.center,
                child: Text(arNum(n), style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
        ),
        SizedBox(height: 16),
        Text(_target > 0 ? '${AppLocale.isEnglish ? 'Completed rounds' : 'الدورات المكتملة'}: ${arNum(_rounds)}' : (AppLocale.isEnglish ? 'Free counter' : 'عدّاد حر')),
        Text(AppLocale.isEnglish ? 'Total tasbeeh today: ${arNum(Store.p.getInt(_dk) ?? 0)}' : 'إجمالي تسبيحات اليوم: ${arNum(Store.p.getInt(_dk) ?? 0)}', style: const TextStyle(color: Colors.grey)),
        SizedBox(height: 12),
        Wrap(spacing: 6, children: [
          for (final t in [33, 99, 100, 0])
            ChoiceChip(
              label: Text(t == 0 ? (AppLocale.isEnglish ? 'No limit' : 'بلا حد') : arNum(t)),
              selected: _target == t,
              onSelected: (_) {
                Store.p.setInt('tt', t);
                setState(() => _target = t);
              },
            ),
        ]),
        SizedBox(height: 8),
        TextButton.icon(onPressed: _reset, icon: Icon(Icons.restart_alt_rounded), label: Text(AppLocale.tr('إعادة ضبط'))),
      ]),
    );
  }
}
