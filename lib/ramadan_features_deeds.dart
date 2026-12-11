part of 'ramadan_features.dart';

class _Deed {
  final int id;
  final IconData icon;
  final String text;
  final bool custom;
  const _Deed(this.id, this.icon, this.text, this.custom);
}

List<Map<String, dynamic>> _customDeeds() {
  try {
    final l = jsonDecode(Store.p.getString('ramDeedsCustom') ?? '[]') as List;
    return [for (final e in l) Map<String, dynamic>.from(e as Map)];
  } catch (_) {
    return [];
  }
}

Set<int> _hiddenDeeds() {
  try {
    final l = jsonDecode(Store.p.getString('ramDeedsHidden') ?? '[]') as List;
    return {for (final e in l) (e as num).toInt()};
  } catch (_) {
    return {};
  }
}

class _DeedDialog extends StatefulWidget {
  final String title, initial;
  final Set<String> taken;
  const _DeedDialog({required this.title, required this.initial, required this.taken});
  @override
  State<_DeedDialog> createState() => _DeedDialogState();
}

class _DeedDialogState extends State<_DeedDialog> {
  late final _ctl = TextEditingController(text: widget.initial);
  String? _err;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _save() {
    final t = _ctl.text.trim();
    if (t.isEmpty) {
      setState(() => _err = rt('اكتب اسم العمل', 'Enter the deed name'));
    } else if (widget.taken.contains(t.toLowerCase())) {
      setState(() => _err = rt('هذا العمل موجود مسبقًا', 'This deed already exists'));
    } else {
      Navigator.pop(context, t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    return AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: c.border)),
      title: Text(widget.title, style: TextStyle(color: c.gold, fontWeight: FontWeight.w900)),
      content: TextField(
        controller: _ctl,
        autofocus: true,
        maxLength: 60,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        onChanged: (_) {
          if (_err != null) setState(() => _err = null);
        },
        decoration: InputDecoration(
          hintText: rt('مثال: قراءة وردٍ من التفسير', 'e.g. Read a page of tafsir'),
          errorText: _err,
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kGold, width: 1.6)),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(rt('إلغاء', 'Cancel'), style: TextStyle(color: c.sub))),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(backgroundColor: kGreen, foregroundColor: Colors.white),
          child: Text(rt('حفظ', 'Save')),
        ),
      ],
    );
  }
}

class DeedsPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const DeedsPage({super.key, required this.season, required this.readOnly});
  @override
  State<DeedsPage> createState() => _DeedsPageState();
}

class _DeedsPageState extends State<DeedsPage> {
  late final _data = RamadanData(widget.season.year);
  late int _day = widget.readOnly ? 1 : widget.season.dayOf(DateTime.now()).clamp(1, widget.season.days).toInt();

  List<_Deed> _visible() {
    final hidden = _hiddenDeeds();
    return [
      for (var i = 0; i < _deeds.length; i++)
        if (!hidden.contains(i)) _Deed(i, _deedIcons[i], rt(_deeds[i][0], _deeds[i][1]), false),
      for (final m in _customDeeds()) _Deed((m['id'] as num).toInt(), Icons.stars_rounded, '${m['t']}', true),
    ];
  }

  Set<String> _taken(int? exceptId) => {for (final d in _visible()) if (d.id != exceptId) d.text.toLowerCase()};

  Future<void> _saveCustom(List<Map<String, dynamic>> l) async {
    await Store.p.setString('ramDeedsCustom', jsonEncode(l));
    if (mounted) setState(() {});
  }

  Future<void> _add() async {
    if (_customDeeds().length >= 20) {
      toast(context, rt('بلغت الحد الأقصى (٢٠ عملًا مخصصًا)', 'Maximum reached (20 custom deeds)'));
      return;
    }
    final t = await showDialog<String>(context: context, builder: (_) => _DeedDialog(title: rt('عمل جديد', 'New deed'), initial: '', taken: _taken(null)));
    if (t == null) return;
    final l = _customDeeds();
    final next = l.fold<int>(99, (m, e) => math.max(m, (e['id'] as num).toInt())) + 1;
    l.add({'id': next, 't': t});
    await _saveCustom(l);
  }

  Future<void> _edit(_Deed d) async {
    final t = await showDialog<String>(context: context, builder: (_) => _DeedDialog(title: rt('تعديل العمل', 'Edit deed'), initial: d.text, taken: _taken(d.id)));
    if (t == null) return;
    final l = _customDeeds();
    final i = l.indexWhere((e) => (e['id'] as num).toInt() == d.id);
    if (i < 0) return;
    l[i]['t'] = t;
    await _saveCustom(l);
  }

  Future<void> _remove(_Deed d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(d.custom ? rt('حذف العمل؟', 'Delete deed?') : rt('إخفاء العمل؟', 'Hide deed?')),
        content: Text(rt('تبقى إنجازاتك السابقة محفوظة.', 'Your past progress stays saved.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(rt('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(d.custom ? rt('حذف', 'Delete') : rt('إخفاء', 'Hide'))),
        ],
      ),
    );
    if (ok != true) return;
    if (d.custom) {
      final l = _customDeeds()..removeWhere((e) => (e['id'] as num).toInt() == d.id);
      await _saveCustom(l);
    } else {
      await Store.p.setString('ramDeedsHidden', jsonEncode((_hiddenDeeds()..add(d.id)).toList()));
      if (mounted) setState(() {});
    }
  }

  Future<void> _restore() async {
    await Store.p.setString('ramDeedsHidden', '[]');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final deeds = _visible();
    final ids = {for (final d in deeds) d.id};
    final open = _lastOpenDay(widget.season, widget.readOnly);
    final last = widget.readOnly ? widget.season.days : open;
    final maxDay = last < 1 ? 1 : last;
    final day = _day.clamp(1, maxDay).toInt();
    final done = _data.values('deeds_$day').where(ids.contains).toSet();
    var total = 0, perfect = 0;
    for (var d = 1; d <= widget.season.days; d++) {
      final n = _data.values('deeds_$d').where(ids.contains).length;
      total += n;
      if (ids.isNotEmpty && n == ids.length) perfect++;
    }
    final canAdd = !widget.readOnly;
    return RPage(title: rt('أعمال الخير اليومية', 'Daily good deeds'), children: [
      RCard(
        child: Column(children: [
          Row(children: [
            IconButton(
              tooltip: rt('اليوم السابق', 'Previous day'),
              icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
              color: c.gold,
              onPressed: day > 1 ? () => setState(() => _day = day - 1) : null,
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(rt('اليوم ${arNum(day)}', 'Day $day'), key: ValueKey(day), textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c.gold)),
              ),
            ),
            IconButton(
              tooltip: rt('اليوم التالي', 'Next day'),
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
              color: c.gold,
              onPressed: day < maxDay ? () => setState(() => _day = day + 1) : null,
            ),
          ]),
          const SizedBox(height: 6),
          RBar(value: ids.isEmpty ? 0 : done.length / ids.length),
          const SizedBox(height: 10),
          Row(children: [
            Text(rt('${arNum(done.length)} / ${arNum(ids.length)} اليوم', '${done.length} / ${ids.length} today'), style: TextStyle(color: c.sub, fontSize: 12.5)),
            const Spacer(),
            Text(rt('المجموع: ${arNum(total)}', 'Total: $total'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(rt('أيام أتممت فيها كل الأعمال: ${arNum(perfect)}', 'Days with every deed done: $perfect'), style: TextStyle(color: c.sub, fontSize: 12.5)),
          ),
        ]),
      ),
      if (deeds.isEmpty)
        RCard(child: Text(rt('لا توجد أعمال ظاهرة. أضف عملًا جديدًا أو استعد الأعمال المخفية.', 'No deeds shown. Add a new deed or restore the hidden ones.'), style: TextStyle(color: c.sub, height: 1.6))),
      for (final d in deeds)
        RCard(
          highlight: done.contains(d.id),
          onTap: day <= open
              ? () async {
                  HapticFeedback.selectionClick();
                  await _data.toggle('deeds_$day', d.id);
                  if (mounted) setState(() {});
                }
              : null,
          child: Row(children: [
            RIconBadge(d.icon),
            const SizedBox(width: 14),
            Expanded(child: Text(d.text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.4))),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done.contains(d.id) ? kGreen : Colors.transparent,
                border: Border.all(color: done.contains(d.id) ? kGold : c.border, width: 1.5),
              ),
              child: done.contains(d.id) ? const Icon(Icons.check_rounded, size: 18, color: kGold) : null,
            ),
            if (canAdd)
              PopupMenuButton<String>(
                tooltip: rt('خيارات', 'Options'),
                icon: Icon(Icons.more_vert_rounded, color: c.sub),
                color: c.card,
                onSelected: (v) => v == 'edit' ? _edit(d) : _remove(d),
                itemBuilder: (_) => [
                  if (d.custom) PopupMenuItem(value: 'edit', child: Text(rt('تعديل', 'Edit'))),
                  PopupMenuItem(value: 'del', child: Text(d.custom ? rt('حذف', 'Delete') : rt('إخفاء', 'Hide'))),
                ],
              ),
          ]),
        ),
      if (canAdd) RGhostButton(icon: Icons.add_circle_outline_rounded, label: rt('إضافة عمل مخصص', 'Add a custom deed'), onTap: _add),
      if (canAdd && _hiddenDeeds().isNotEmpty) RGhostButton(icon: Icons.restore_rounded, label: rt('استعادة الأعمال المخفية', 'Restore hidden deeds'), onTap: _restore),
    ]);
  }
}

// ───────────────────────── أدعية رمضان ─────────────────────────
