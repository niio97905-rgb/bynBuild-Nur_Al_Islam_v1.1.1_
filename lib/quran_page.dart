import 'dart:async';
import 'package:flutter/material.dart';
import 'locale.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:share_plus/share_plus.dart';
import 'services.dart';
import 'ui.dart';
import 'mushaf_page.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  final _c = TextEditingController();
  late Future<List<dynamic>> _f = Quran.surahs();
  List<dynamic>? _matches;
  bool _busy = false;
  int _searchToken = 0;
  String? _err;
  static final _dia = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _norm(String s) => s
      .replaceAll(_dia, '')
      .replaceAll('ٱ', 'ا')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  void _open(int n, String name, int idx) => Navigator.push(
          context, MaterialPageRoute(builder: (_) => SurahPage(number: n, name: name, start: idx)))
      .then((_) => setState(() {}));

  Future<void> _searchAyat() async {
    final q = _c.text.trim();
    if (q.length < 2) {
      toast(context, AppLocale.tr('اكتب كلمة للبحث (حرفان على الأقل)'));
      return;
    }
    final token = ++_searchToken;
    setState(() {
      _busy = true;
      _err = null;
      _matches = null;
    });
    try {
      final m = await Quran.search(q);
      if (!mounted || token != _searchToken) return;
      setState(() {
        _matches = m;
        _busy = false;
      });
    } catch (e) {
      if (mounted && token == _searchToken) {
        setState(() {
          _busy = false;
          _err = errMsg(e);
        });
      }
    }
  }

  Widget _results() {
    final m = _matches!;
    if (m.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.search_off_rounded, size: 42, color: Colors.grey),
            SizedBox(height: 10),
            Text(AppLocale.tr('لا توجد آيات تطابق البحث')),
            Text(AppLocale.tr('جرّب كلمة أخرى أو تأكد من كتابة الكلمة بشكل صحيح'), textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ),
      );
    }
    final shown = m.length > 100 ? 100 : m.length;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: shown + 1,
      itemBuilder: (c, i) {
        if (i == 0) return Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${AppLocale.tr('عدد النتائج')}: ${arNum(m.length)}${m.length > 100 ? (AppLocale.isEnglish ? ' (first 100 shown)' : ' (يُعرض أول ١٠٠)') : ''}'));
        final e = m[i - 1];
        final s = e['surah'] as Map;
        return Panel(
          onTap: () => _open(s['number'] as int, AppLocale.isEnglish ? '${s['englishName']}' : '${s['name']}', (e['numberInSurah'] as int) - 1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${e['text']}', style: const TextStyle(fontSize: 19, height: 1.9)),
            SizedBox(height: 4),
            Text(AppLocale.isEnglish ? '${s['englishName']} — Verse ${arNum(e['numberInSurah'])}' : '${s['name']} — الآية ${arNum(e['numberInSurah'])}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        );
      },
    );
  }

  Widget _list() => FutureBuilder<List<dynamic>>(
        future: _f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return Center(child: CircularProgressIndicator());
          if (s.hasError) return ErrorBox(msg: errMsg(s.error!), onRetry: () => setState(() => _f = Quran.surahs()));
          final q = _norm(_c.text.trim());
          final all = s.data!;
          final list = q.isEmpty
              ? all
              : all
                  .where((e) =>
                      _norm('${e['name']}').contains(q) ||
                      '${e['englishName']}'.toLowerCase().contains(q.toLowerCase()) ||
                      '${e['number']}' == q)
                  .toList();
          final last = Store.p.getString('last');
          final showLast = q.isEmpty && last != null && last.contains(':');
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
            itemCount: list.length + (showLast ? 1 : 0),
            itemBuilder: (c, i) {
              if (showLast && i == 0) {
                final parts = last.split(':');
                final n = int.tryParse(parts[0]) ?? 1;
                final idx = int.tryParse(parts[1]) ?? 0;
                final name = Store.p.getString('lastName') ?? '';
                return Panel(
                  gradient: const LinearGradient(colors: [kGreen, Color(0xFF0F7A4F)]),
                  onTap: () => _open(n, name, idx),
                  child: Row(children: [
                    Icon(Icons.bookmark_rounded, color: kGold),
                    SizedBox(width: 10),
                    Expanded(
                        child: Text(AppLocale.isEnglish ? 'Continue reading: $name — Verse ${arNum(idx + 1)}' : 'متابعة القراءة: $name — الآية ${arNum(idx + 1)}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                    Icon(Icons.chevron_left_rounded, color: Colors.white),
                  ]),
                );
              }
              final e = list[i - (showLast ? 1 : 0)];
              return Panel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                onTap: () => _open(e['number'] as int, AppLocale.isEnglish ? '${e['englishName']}' : '${e['name']}', 0),
                child: Row(children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: iconGreen(context).withValues(alpha: .11),
                    foregroundColor: iconGreen(context),
                    child: Text(arNum(e['number']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(AppLocale.isEnglish ? '${e['englishName']}' : '${e['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    SizedBox(height: 2),
                    Text(AppLocale.isEnglish ? '${e['revelationType']} • ${arNum(e['numberOfAyahs'])} verses' : '${e['revelationType'] == 'Meccan' ? 'مكية' : 'مدنية'} • ${arNum(e['numberOfAyahs'])} آية',
                        style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ])),
                  Flexible(child: Text('${e['englishName']}', textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 11))),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_left_rounded, color: iconGreen(context)),
                ]),
              );
            },
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocale.tr('القرآن الكريم')),
        actions: [
          IconButton(
            tooltip: AppLocale.tr('مصحف المدينة'),
            icon: const Icon(Icons.auto_stories_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MushafPage())),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            controller: _c,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() { _searchToken++; _busy = false; _err = null; _matches = null; }),
            onSubmitted: (_) => _searchAyat(),
            decoration: InputDecoration(
              hintText: AppLocale.tr('ابحث عن سورة، أو في نص الآيات'),
              prefixIcon: Icon(Icons.search_rounded),
              suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                if (_c.text.isNotEmpty) IconButton(tooltip: AppLocale.tr('مسح البحث'), icon: Icon(Icons.close_rounded), onPressed: () { _c.clear(); setState(() { _searchToken++; _busy = false; _matches = null; _err = null; }); }),
                IconButton(tooltip: AppLocale.tr('بحث في نص الآيات'), icon: Icon(Icons.manage_search_rounded), onPressed: _searchAyat),
              ]),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Expanded(
          child: _busy
              ? Center(child: CircularProgressIndicator())
              : _err != null
                  ? ErrorBox(msg: _err!, onRetry: _searchAyat)
                  : _matches != null
                      ? _results()
                      : _list(),
        ),
      ]),
    );
  }
}

class SurahPage extends StatefulWidget {
  final int number;
  final String name;
  final int start;
  const SurahPage({super.key, required this.number, required this.name, this.start = 0});
  @override
  State<SurahPage> createState() => _SurahPageState();
}

class _SurahPageState extends State<SurahPage> {
  List<dynamic>? _d;
  String? _err;
  final _sc = ScrollController();
  List<GlobalKey> _keys = [];
  AudioPlayer? _pl;
  final List<StreamSubscription<dynamic>> _audioSubs = [];
  bool _audioErrorShown = false;
  Timer? _sleepTimer;
  int _cur = -1;
  bool _playing = false;
  bool _loop = false;
  double _spd = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final sub in _audioSubs) { unawaited(sub.cancel()); }
    _audioSubs.clear();
    _sleepTimer?.cancel();
    _pl?.dispose();
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final d = await Quran.surah(widget.number);
      if (!mounted) return;
      final n = (d[0]['ayahs'] as List).length;
      setState(() {
        _d = d;
        _keys = List.generate(n, (_) => GlobalKey());
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (widget.start > 0 && widget.start < _keys.length) {
          final c = _keys[widget.start].currentContext;
          if (c != null) Scrollable.ensureVisible(c, alignment: .1);
        }
      });
    } catch (e) {
      if (mounted) setState(() => _err = errMsg(e));
    }
  }

  Future<void> _goSurah(int n) async {
    try {
      final l = await Quran.surahs();
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => SurahPage(number: n, name: AppLocale.isEnglish ? '${l[n - 1]['englishName']}' : '${l[n - 1]['name']}')));
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  void _save(int i) {
    Store.p.setString('last', '${widget.number}:$i');
    Store.p.setString('lastName', widget.name);
  }

  void _saveScroll() {
    if (!mounted || _keys.isEmpty) return;
    final top = MediaQuery.of(context).padding.top + kToolbarHeight;
    for (var i = 0; i < _keys.length; i++) {
      final c = _keys[i].currentContext;
      if (c == null) continue;
      final ro = c.findRenderObject();
      if (ro is! RenderBox || !ro.attached) continue;
      final y = ro.localToGlobal(Offset.zero).dy + ro.size.height;
      if (y > top + 8) {
        _save(i);
        return;
      }
    }
  }

  void _scrollTo(int i) {
    if (i < 0 || i >= _keys.length) return;
    final c = _keys[i].currentContext;
    if (c != null) Scrollable.ensureVisible(c, alignment: .25, duration: const Duration(milliseconds: 400));
  }

  AudioPlayer _ensure() {
    if (_pl != null) return _pl!;
    final p = AudioPlayer();
    _pl = p;
    _audioSubs.add(p.currentIndexStream.listen((i) {
      if (!mounted || i == null) return;
      setState(() => _cur = i);
      _scrollTo(i);
    }));
    _audioSubs.add(p.playingStream.listen((v) {
      if (mounted) setState(() => _playing = v);
    }));
    _audioSubs.add(p.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        p.pause();
        if (mounted) {
          setState(() {
            _cur = -1;
            _playing = false;
          });
        }
      }
    }));
    _audioSubs.add(p.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) {
      if (mounted && !_audioErrorShown) {
        _audioErrorShown = true;
        toast(context, AppLocale.tr('تعذّر تشغيل التلاوة. تأكد من الاتصال بالإنترنت.'));
      }
    }));
    return p;
  }

  Future<void> _play(int from) async {
    try {
      _audioErrorShown = false;
      final p = _ensure();
      final ar = _d![0]['ayahs'] as List;
      final src = ConcatenatingAudioSource(children: [
        for (final a in ar)
          AudioSource.uri(
            Uri.parse('https://cdn.islamic.network/quran/audio/128/${Store.reciter}/${a['number']}.mp3'),
            tag: MediaItem(
              id: '${a['number']}',
              title: '${widget.name} — ${AppLocale.tr('الآية')} ${a['numberInSurah']}',
              album: AppLocale.tr('القرآن الكريم'),
              artist: reciters[Store.reciter] ?? '',
            ),
          ),
      ]);
      await p.setAudioSource(src, initialIndex: from);
      await p.setLoopMode(_loop ? LoopMode.one : LoopMode.off);
      await p.setSpeed(_spd);
      p.play();
    } catch (e) {
      if (mounted) toast(context, AppLocale.tr('تعذّر تشغيل التلاوة. تأكد من الاتصال بالإنترنت.'));
    }
  }

  Future<void> _toggle() async {
    final p = _pl;
    if (p != null && _cur >= 0) {
      if (p.playing) {
        await p.pause();
      } else {
        p.play();
      }
    } else {
      await _play(0);
    }
  }

  Future<void> _stop() async {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    await _pl?.stop();
    if (mounted) {
      setState(() {
        _cur = -1;
        _playing = false;
      });
    }
  }

  Future<void> _sleepTimerDialog() async {
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.all(14), child: Text(AppLocale.tr('مؤقت النوم'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
          for (final m in [5, 10, 15, 30, 45, 60])
            ListTile(
              title: Text(AppLocale.isEnglish ? '$m minutes' : '${arNum(m)} دقيقة'),
              onTap: () => Navigator.pop(c, m),
            ),
          ListTile(
            leading: const Icon(Icons.timer_off_rounded),
            title: Text(AppLocale.tr('إلغاء المؤقت')),
            onTap: () => Navigator.pop(c, 0),
          ),
        ]),
      ),
    );
    if (!mounted || minutes == null) return;
    _sleepTimer?.cancel();
    if (minutes == 0) {
      _sleepTimer = null;
      if (mounted) setState(() {});
      toast(context, AppLocale.tr('تم إلغاء مؤقت النوم'));
      return;
    }
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      await _pl?.pause();
      if (!mounted) return;
      setState(() { _playing = false; _sleepTimer = null; });
      toast(context, AppLocale.tr('انتهى مؤقت النوم وتم إيقاف التلاوة'));
    });
    if (mounted) setState(() {});
    toast(context, AppLocale.isEnglish ? 'Sleep timer set for $minutes minutes' : 'تم ضبط مؤقت النوم لمدة ${arNum(minutes)} دقيقة');
  }

  void _sheet(int i) {
    final a = (_d![0]['ayahs'] as List)[i];
    final inS = a['numberInSurah'] as int;
    final t = Quran.clean('${a['text']}', widget.number, inS);
    final tafsir = '${(_d![1]['ayahs'] as List)[i]['text']}';
    final en = '${(_d![2]['ayahs'] as List)[i]['text']}';
    final full = '$t ﴿${arNum(inS)}﴾';
    _save(i);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * .8),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(full, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 2)),
            Wrap(spacing: 4, children: [
              TextButton.icon(
                  onPressed: () {
                    Navigator.pop(c);
                    _play(i);
                  },
                  icon: Icon(Icons.play_arrow_rounded),
                  label: Text(AppLocale.tr('استماع من هنا'))),
              TextButton.icon(
                  onPressed: () => Share.share('$full\n[${widget.name}: ${arNum(inS)}]\n— تطبيق نور الإسلام'),
                  icon: Icon(Icons.share_rounded),
                  label: Text(AppLocale.tr('مشاركة'))),
              TextButton.icon(
                  onPressed: () async {
                    await Store.toggleFav('q|${a['number']}', full, widget.name);
                    if (c.mounted) toast(c, AppLocale.tr(Store.isFav('q|${a['number']}') ? 'أُضيفت إلى المفضلة' : 'أُزيلت من المفضلة'));
                  },
                  icon: ValueListenableBuilder<int>(
                    valueListenable: Store.favTick,
                    builder: (_, __, ___) => Icon(
                      Store.isFav('q|${a['number']}')
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: kGold,
                    ),
                  ),
                  label: Text(AppLocale.tr('مفضلة'))),
            ]),
            Divider(),
            Text(AppLocale.tr('التفسير الميسّر'), style: TextStyle(fontWeight: FontWeight.bold, color: kGold)),
            SizedBox(height: 6),
            Text(tafsir, style: const TextStyle(fontSize: 17, height: 1.8)),
            SizedBox(height: 14),
            Text('Translation (Sahih International)', style: TextStyle(fontWeight: FontWeight.bold, color: kGold)),
            SizedBox(height: 6),
            Directionality(textDirection: TextDirection.ltr, child: Text(en, style: const TextStyle(fontSize: 15, height: 1.6))),
          ]),
        ),
      ),
    );
  }

  void _fontDialog() {
    showModalBottomSheet(
      context: context,
      builder: (c) => ValueListenableBuilder<double>(
        valueListenable: Store.fontSize,
        builder: (_, v, __) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(AppLocale.isEnglish ? 'Font size: ${arNum(v.round())}' : 'حجم الخط: ${arNum(v.round())}'),
            Slider(
              min: 18,
              max: 44,
              value: v,
              onChanged: (x) => Store.fontSize.value = x,
              onChangeEnd: (x) => Store.p.setDouble('fs', x),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _ayah(int i, dynamic a, double fs) {
    final inS = a['numberInSurah'] as int;
    final t = Quran.clean('${a['text']}', widget.number, inS);
    return Container(
      key: _keys[i],
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: i == _cur ? kGold.withValues(alpha: .2) : null, borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _sheet(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Text('$t ﴿${arNum(inS)}﴾', textAlign: TextAlign.justify, style: TextStyle(fontSize: fs, height: 2.0)),
        ),
      ),
    );
  }

  Widget _reader() {
    final ar = _d![0]['ayahs'] as List;
    final bas = (widget.number == 1 || widget.number == 9) ? '' : Quran.basmala('${ar[0]['text']}');
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _saveScroll();
        return false;
      },
      child: SingleChildScrollView(
        controller: _sc,
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        child: ValueListenableBuilder<double>(
          valueListenable: Store.fontSize,
          builder: (c, fs, _) => Column(children: [
            Panel(
              gradient: const LinearGradient(colors: [kGreen, Color(0xFF0F7A4F)]),
              child: SizedBox(
                width: double.infinity,
                child: Column(children: [
                  Text(widget.name, style: const TextStyle(color: kGold, fontSize: 24, fontWeight: FontWeight.bold)),
                  if (bas.isNotEmpty) Text(bas, style: const TextStyle(color: Colors.white, fontSize: 22, height: 2)),
                ]),
              ),
            ),
            for (var i = 0; i < ar.length; i++) _ayah(i, ar[i], fs),
            SizedBox(height: 8),
            Row(children: [
              if (widget.number > 1)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FilledButton.tonal(onPressed: () => _goSurah(widget.number - 1), child: Text(AppLocale.tr('السورة السابقة'))))),
              if (widget.number < 114)
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: FilledButton.tonal(onPressed: () => _goSurah(widget.number + 1), child: Text(AppLocale.tr('السورة التالية'))))),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _bar() => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Row(children: [
            PopupMenuButton<String>(
              tooltip: AppLocale.tr('القارئ'),
              onSelected: (v) {
                setState(() => Store.reciter = v);
                if (_cur >= 0) _play(_cur);
              },
              itemBuilder: (_) => [for (final e in reciters.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.record_voice_over_rounded),
                SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 80),
                  child: Text(reciters[Store.reciter] ?? '', overflow: TextOverflow.ellipsis),
                ),
              ]),
            ),
            const Spacer(),
            IconButton(
              tooltip: AppLocale.tr('تكرار الآية'),
              onPressed: () {
                setState(() => _loop = !_loop);
                _pl?.setLoopMode(_loop ? LoopMode.one : LoopMode.off);
              },
              icon: Icon(Icons.repeat_one_rounded, color: _loop ? kGold : null),
            ),
            TextButton(
              onPressed: () {
                const l = [1.0, 1.25, 1.5, 0.75];
                final n = l[(l.indexOf(_spd) + 1) % l.length];
                setState(() => _spd = n);
                _pl?.setSpeed(n);
              },
              child: Text('${_spd}x'),
            ),
            IconButton(tooltip: AppLocale.tr('مؤقت النوم'), onPressed: _sleepTimerDialog, icon: Icon(Icons.timer_outlined, color: _sleepTimer == null ? null : kGold)),
            IconButton(onPressed: _stop, icon: Icon(Icons.stop_circle_rounded)),
            FilledButton.icon(
              onPressed: _toggle,
              icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              label: Text(AppLocale.tr(_playing ? 'إيقاف' : 'استماع')),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_stories_rounded),
            tooltip: AppLocale.tr('مصحف المدينة'),
            onPressed: () {
              final ayahs = _d![0]['ayahs'] as List;
              final idx = _cur >= 0 ? _cur : widget.start;
              final page = (ayahs[idx.clamp(0, ayahs.length - 1).toInt()] as Map)['page'] as int? ?? 1;
              Navigator.push(context, MaterialPageRoute(builder: (_) => MushafPage(initialPage: page)));
            },
          ),
          IconButton(icon: const Icon(Icons.text_fields_rounded), tooltip: AppLocale.tr('حجم الخط'), onPressed: _fontDialog),
        ],
      ),
      body: _err != null
          ? ErrorBox(msg: _err!, onRetry: _load)
          : _d == null
              ? Center(child: CircularProgressIndicator())
              : _reader(),
      bottomNavigationBar: _d == null ? null : _bar(),
    );
  }
}
