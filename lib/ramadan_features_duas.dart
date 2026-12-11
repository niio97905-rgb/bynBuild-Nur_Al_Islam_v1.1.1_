part of 'ramadan_features.dart';

class _Dua {
  final String id, cat, occAr, occEn, ar, en, srcAr, srcEn;
  const _Dua(this.id, this.cat, this.occAr, this.occEn, this.ar, this.en, this.srcAr, this.srcEn);
}

const _duaCats = [
  ['all', 'الكل', 'All'],
  ['fav', 'المفضلة', 'Favorites'],
  ['fast', 'الصيام والإفطار', 'Fasting & iftar'],
  ['night', 'القيام وليلة القدر', 'Night prayer & Qadr'],
  ['quran', 'أدعية قرآنية', 'Quranic duas'],
  ['general', 'أدعية جامعة', 'General duas'],
];

const _duas = [
  _Dua('hilal', 'fast', 'عند رؤية الهلال', 'On sighting the crescent', 'اللَّهُمَّ أَهِلَّهُ عَلَيْنَا بِالْيُمْنِ وَالْإِيمَانِ، وَالسَّلَامَةِ وَالْإِسْلَامِ، رَبِّي وَرَبُّكَ اللَّهُ',
      'O Allah, bring it upon us with blessing, faith, safety and Islam. My Lord and your Lord is Allah.', 'رواه الترمذي', 'Al-Tirmidhi'),
  _Dua('iftar', 'fast', 'عند الإفطار', 'At iftar', 'ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ',
      'The thirst is gone, the veins are moistened and the reward is confirmed, if Allah wills.', 'رواه أبو داود', 'Abu Dawud'),
  _Dua('guest', 'fast', 'إذا أفطرت عند أحد', 'When breaking fast as a guest', 'أَفْطَرَ عِنْدَكُمُ الصَّائِمُونَ، وَأَكَلَ طَعَامَكُمُ الْأَبْرَارُ، وَصَلَّتْ عَلَيْكُمُ الْمَلَائِكَةُ',
      'May the fasting break their fast with you, the righteous eat your food, and the angels pray for you.', 'رواه أبو داود', 'Abu Dawud'),
  _Dua('insult', 'fast', 'إذا سابّك أحد وأنت صائم', 'If someone insults you while fasting', 'إِنِّي صَائِمٌ', 'I am fasting.', 'متفق عليه', 'Agreed upon'),
  _Dua('after_meal', 'fast', 'بعد الطعام', 'After eating', 'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا، وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
      'Praise be to Allah who fed me this and provided it for me without any might or power from me.', 'رواه أبو داود والترمذي', 'Abu Dawud and Al-Tirmidhi'),
  _Dua('qadr', 'night', 'ليلة القدر', 'Laylat al-Qadr', 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 'O Allah, You are Pardoning and love to pardon, so pardon me.', 'رواه الترمذي وابن ماجه', 'Al-Tirmidhi and Ibn Majah'),
  _Dua('qunut', 'night', 'دعاء القنوت في الوتر', 'Qunut supplication in Witr',
      'اللَّهُمَّ اهْدِنِي فِيمَنْ هَدَيْتَ، وَعَافِنِي فِيمَنْ عَافَيْتَ، وَتَوَلَّنِي فِيمَنْ تَوَلَّيْتَ، وَبَارِكْ لِي فِيمَا أَعْطَيْتَ، وَقِنِي شَرَّ مَا قَضَيْتَ، فَإِنَّكَ تَقْضِي وَلَا يُقْضَى عَلَيْكَ، وَإِنَّهُ لَا يَذِلُّ مَنْ وَالَيْتَ، تَبَارَكْتَ رَبَّنَا وَتَعَالَيْتَ',
      'O Allah, guide me among those You have guided, pardon me among those You have pardoned, take me into Your care among those You have taken, bless me in what You have given, and protect me from the evil of what You have decreed. You decree and none decrees over You; whomever You support is never humbled. Blessed are You, our Lord, and Exalted.',
      'رواه أبو داود والترمذي والنسائي', 'Abu Dawud, Al-Tirmidhi and Al-Nasa\'i'),
  _Dua('refuge', 'night', 'في الوتر', 'In Witr', 'اللَّهُمَّ إِنِّي أَعُوذُ بِرِضَاكَ مِنْ سَخَطِكَ، وَبِمُعَافَاتِكَ مِنْ عُقُوبَتِكَ، وَأَعُوذُ بِكَ مِنْكَ، لَا أُحْصِي ثَنَاءً عَلَيْكَ أَنْتَ كَمَا أَثْنَيْتَ عَلَى نَفْسِكَ',
      'O Allah, I seek refuge in Your pleasure from Your anger, and in Your pardon from Your punishment, and I seek refuge in You from You. I cannot count Your praise; You are as You have praised Yourself.',
      'رواه أبو داود والترمذي وابن ماجه', 'Abu Dawud, Al-Tirmidhi and Ibn Majah'),
  _Dua('q127', 'quran', 'دعاء إبراهيم وإسماعيل', 'Supplication of Ibrahim and Ismail', 'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ',
      'Our Lord, accept this from us. You are the All-Hearing, the All-Knowing.', 'سورة البقرة: ١٢٧', 'Al-Baqarah 2:127'),
  _Dua('q201', 'quran', 'خيري الدنيا والآخرة', 'Good in this world and the next', 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      'Our Lord, give us good in this world and good in the Hereafter, and protect us from the punishment of the Fire.', 'سورة البقرة: ٢٠١', 'Al-Baqarah 2:201'),
  _Dua('q8', 'quran', 'الثبات على الهداية', 'Steadfastness upon guidance', 'رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِنْ لَدُنْكَ رَحْمَةً إِنَّكَ أَنْتَ الْوَهَّابُ',
      'Our Lord, do not let our hearts deviate after You have guided us, and grant us mercy from Yourself. You are the Bestower.', 'سورة آل عمران: ٨', 'Al Imran 3:8'),
  _Dua('q24', 'quran', 'الدعاء للوالدين', 'Dua for parents', 'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا', 'My Lord, have mercy on them as they raised me when I was small.', 'سورة الإسراء: ٢٤', 'Al-Isra 17:24'),
  _Dua('worship', 'general', 'الإعانة على العبادة', 'Help in worship', 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
      'O Allah, help me to remember You, to thank You, and to worship You well.', 'رواه أبو داود والنسائي', 'Abu Dawud and Al-Nasa\'i'),
  _Dua('heart', 'general', 'تثبيت القلب', 'Firmness of the heart', 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ', 'O Turner of hearts, make my heart firm upon Your religion.', 'رواه الترمذي', 'Al-Tirmidhi'),
  _Dua('guidance', 'general', 'الهدى والتقى', 'Guidance and piety', 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
      'O Allah, I ask You for guidance, piety, chastity and self-sufficiency.', 'رواه مسلم', 'Muslim'),
  _Dua('soul', 'general', 'تزكية النفس', 'Purification of the soul', 'اللَّهُمَّ آتِ نَفْسِي تَقْوَاهَا، وَزَكِّهَا أَنْتَ خَيْرُ مَنْ زَكَّاهَا، أَنْتَ وَلِيُّهَا وَمَوْلَاهَا',
      'O Allah, grant my soul its piety and purify it; You are the best to purify it, You are its Guardian and Master.', 'رواه مسلم', 'Muslim'),
];

class RamadanDuasPage extends StatefulWidget {
  const RamadanDuasPage({super.key});
  @override
  State<RamadanDuasPage> createState() => _RamadanDuasPageState();
}

class _RamadanDuasPageState extends State<RamadanDuasPage> {
  String _cat = 'all';
  late Set<String> _favs = _loadFavs();

  Set<String> _loadFavs() {
    try {
      final l = jsonDecode(Store.p.getString('ramDuaFavs') ?? '[]') as List;
      return {for (final e in l) '$e'};
    } catch (_) {
      return {};
    }
  }

  Future<void> _toggleFav(String id) async {
    HapticFeedback.selectionClick();
    final next = {..._favs};
    if (!next.remove(id)) next.add(id);
    await Store.p.setString('ramDuaFavs', jsonEncode(next.toList()));
    if (mounted) setState(() => _favs = next);
  }

  String _text(_Dua d) => '${d.ar}\n[${rt(d.srcAr, d.srcEn)}]';

  Future<void> _copy(_Dua d) async {
    await Clipboard.setData(ClipboardData(text: _text(d)));
    if (mounted) toast(context, rt('تم نسخ الدعاء', 'Dua copied'));
  }

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final list = [
      for (final d in _duas)
        if (_cat == 'all' || (_cat == 'fav' ? _favs.contains(d.id) : d.cat == _cat)) d
    ];
    return RPage(title: rt('أدعية رمضان', 'Ramadan duas'), children: [
      SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final k in _duaCats)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  selected: _cat == k[0],
                  onSelected: (_) => setState(() => _cat = k[0]),
                  avatar: k[0] == 'fav' ? Icon(Icons.star_rounded, size: 16, color: c.gold) : null,
                  label: Text(rt(k[1], k[2]), style: TextStyle(fontWeight: FontWeight.w800, color: _cat == k[0] ? (c.dark ? kGold : kGreen) : c.sub)),
                  selectedColor: kGold.withValues(alpha: c.dark ? .2 : .26),
                  backgroundColor: c.card,
                  side: BorderSide(color: _cat == k[0] ? kGold : c.border),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      if (list.isEmpty)
        RCard(
          child: Row(children: [
            const RIconBadge(Icons.star_border_rounded),
            const SizedBox(width: 12),
            Expanded(child: Text(rt('لم تضف أدعية إلى المفضلة بعد. اضغط على النجمة في أي دعاء.', 'No favorites yet. Tap the star on any dua.'), style: TextStyle(color: c.sub, height: 1.6))),
          ]),
        ),
      for (final d in list)
        RCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 6),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: kGold.withValues(alpha: c.dark ? .13 : .16), borderRadius: BorderRadius.circular(20), border: Border.all(color: kGold.withValues(alpha: .5))),
              child: Text(rt(d.occAr, d.occEn), textAlign: TextAlign.center, style: TextStyle(color: c.gold, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text(d.ar, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, height: 2)),
            ),
            if (AppLocale.isEnglish)
              Padding(padding: const EdgeInsetsDirectional.only(top: 8, end: 8), child: Text(d.en, textAlign: TextAlign.center, style: TextStyle(color: c.sub, height: 1.6))),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(rt(d.srcAr, d.srcEn), style: TextStyle(color: c.sub, fontSize: 12))),
              IconButton(
                tooltip: _favs.contains(d.id) ? rt('إزالة من المفضلة', 'Remove from favorites') : rt('إضافة إلى المفضلة', 'Add to favorites'),
                icon: Icon(_favs.contains(d.id) ? Icons.star_rounded : Icons.star_border_rounded, color: c.gold),
                onPressed: () => _toggleFav(d.id),
              ),
              IconButton(tooltip: rt('نسخ', 'Copy'), icon: Icon(Icons.copy_rounded, color: c.gold), onPressed: () => _copy(d)),
              IconButton(
                tooltip: rt('مشاركة', 'Share'),
                icon: Icon(Icons.share_rounded, color: c.gold),
                onPressed: () => Share.share('${_text(d)}\n— ${AppLocale.tr('نور الإسلام')}'),
              ),
            ]),
          ]),
        ),
    ]);
  }
}

// ───────────────────────── زكاة الفطر ─────────────────────────
// [العربية، English، رمز العملة]
const _countries = [
  ['السعودية', 'Saudi Arabia', 'SAR'],
  ['الإمارات', 'United Arab Emirates', 'AED'],
  ['الكويت', 'Kuwait', 'KWD'],
  ['قطر', 'Qatar', 'QAR'],
  ['البحرين', 'Bahrain', 'BHD'],
  ['عُمان', 'Oman', 'OMR'],
  ['مصر', 'Egypt', 'EGP'],
  ['الأردن', 'Jordan', 'JOD'],
  ['العراق', 'Iraq', 'IQD'],
  ['سوريا', 'Syria', 'SYP'],
  ['لبنان', 'Lebanon', 'LBP'],
  ['فلسطين', 'Palestine', 'ILS'],
  ['اليمن', 'Yemen', 'YER'],
  ['السودان', 'Sudan', 'SDG'],
  ['ليبيا', 'Libya', 'LYD'],
  ['تونس', 'Tunisia', 'TND'],
  ['الجزائر', 'Algeria', 'DZD'],
  ['المغرب', 'Morocco', 'MAD'],
  ['تركيا', 'Türkiye', 'TRY'],
  ['باكستان', 'Pakistan', 'PKR'],
  ['إندونيسيا', 'Indonesia', 'IDR'],
  ['ماليزيا', 'Malaysia', 'MYR'],
  ['دولة أخرى', 'Other country', ''],
];

class FitrPage extends StatefulWidget {
  final RamadanSeason season;
  final bool readOnly;
  const FitrPage({super.key, required this.season, required this.readOnly});
  @override
  State<FitrPage> createState() => _FitrPageState();
}

class _FitrPageState extends State<FitrPage> {
  late final _data = RamadanData(widget.season.year);
  late final _people = TextEditingController(text: _fmt(_data.number('people')));
  late final _value = TextEditingController(text: _fmt(_data.number('value')));
  late final _price = TextEditingController(text: _fmt(_data.number('price')));

  @override
  void dispose() {
    _people.dispose();
    _value.dispose();
    _price.dispose();
    super.dispose();
  }

  static String _fmt(double v) {
    if (v <= 0) return '';
    return v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  double _parse(String s) {
    var latin = s
        .replaceAllMapped(RegExp('[٠-٩]'), (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}')
        .replaceAll('٬', ',')
        .replaceAll('٫', '.')
        .replaceAll(RegExp(r'\s+'), '');
    final comma = latin.lastIndexOf(',');
    final dot = latin.lastIndexOf('.');
    if (comma >= 0 && dot >= 0) {
      // The last separator is treated as the decimal separator.
      if (comma > dot) {
        latin = latin.replaceAll('.', '').replaceAll(',', '.');
      } else {
        latin = latin.replaceAll(',', '');
      }
    } else if (comma >= 0) {
      // A comma followed by exactly three digits is likely a thousands separator.
      if (RegExp(r',\d{3}(,|$)').hasMatch(latin)) {
        latin = latin.replaceAll(',', '');
      } else {
        latin = latin.replaceAll(',', '.');
      }
    }
    final v = double.tryParse(latin) ?? 0;
    return v.isFinite && v > 0 ? v : 0;
  }

  Future<void> _save(String key, double v) async {
    await _data.setNumber(key, v);
    if (mounted) setState(() {});
  }

  Future<void> _setPeople(int n) async {
    final v = n.clamp(0, 999).toInt();
    _people.text = v == 0 ? '' : '$v';
    await _save('people', v.toDouble());
  }

  InputDecoration _dec(String label, IconData icon, {String? suffix}) {
    final c = RC.of(context);
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixText: suffix,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide(color: c.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: kGold, width: 1.6)),
    );
  }

  Widget _numField(TextEditingController ctl, String key, String label, IconData icon, {String? suffix}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: ctl,
          enabled: !widget.readOnly,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _dec(label, icon, suffix: suffix),
          onChanged: (v) => _save(key, _parse(v)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = RC.of(context);
    final people = _data.number('people').floor();
    final value = _data.number('value');
    final total = people * value;
    final paid = _data.values('paid').isNotEmpty;
    final ci = _data.number('country').toInt() - 1;
    final country = ci >= 0 && ci < _countries.length ? _countries[ci] : null;
    final code = country == null ? '' : country[2];
    final price = _data.number('price');
    final saa = _data.number('saa');
    final suggested = price * saa;
    final totalText = '${arNum(total.toStringAsFixed(2))}${code.isEmpty ? '' : ' $code'}';
    final summary = rt('زكاة الفطر: ${arNum(people)} × ${arNum(_fmt(value))} = $totalText', 'Zakat al-Fitr: $people × ${_fmt(value)} = $totalText');
    return RPage(title: rt('زكاة الفطر', 'Zakat al-Fitr'), children: [
      RCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const RIconBadge(Icons.info_outline_rounded, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              rt('زكاة الفطر صاع من طعام عن كل فرد، وتُخرج قبل صلاة العيد. وفي إخراج قيمتها نقدًا خلاف بين العلماء، فارجع إلى الجهة المعتمدة في بلدك.',
                  'Zakat al-Fitr is one sa\' of staple food per person, given before the Eid prayer. Scholars differ about paying its value in money, so follow your local authority.'),
              style: const TextStyle(height: 1.7, fontSize: 13.5),
            ),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<int>(
          value: country == null ? null : ci,
          isExpanded: true,
          dropdownColor: c.card,
          decoration: _dec(rt('الدولة', 'Country'), Icons.public_rounded),
          hint: Text(rt('اختر دولتك', 'Select your country')),
          items: [
            for (var i = 0; i < _countries.length; i++)
              DropdownMenuItem<int>(value: i, child: Text(_countries[i][2].isEmpty ? rt(_countries[i][0], _countries[i][1]) : '${rt(_countries[i][0], _countries[i][1])} — ${_countries[i][2]}')),
          ],
          onChanged: widget.readOnly ? null : (v) => _save('country', ((v ?? -1) + 1).toDouble()),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          IconButton.outlined(tooltip: rt('إنقاص فرد', 'Remove one'), onPressed: widget.readOnly || people <= 0 ? null : () => _setPeople(people - 1), icon: const Icon(Icons.remove_rounded), color: c.gold),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _people,
              enabled: !widget.readOnly,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: _dec(rt('عدد أفراد الأسرة', 'Family members'), Icons.groups_rounded),
              onChanged: (v) => _save('people', _parse(v).floorToDouble().clamp(0, 999).toDouble()),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(tooltip: rt('إضافة فرد', 'Add one'), onPressed: widget.readOnly || people >= 999 ? null : () => _setPeople(people + 1), icon: const Icon(Icons.add_rounded), color: c.gold),
        ]),
      ),
      _numField(_value, 'value', rt('قيمة زكاة الفرد (حسب بلدك)', 'Value per person (your country)'), Icons.payments_rounded, suffix: code.isEmpty ? null : code),
      RCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const RIconBadge(Icons.scale_rounded, size: 38),
            const SizedBox(width: 12),
            Expanded(child: Text(rt('مساعد الحساب (اختياري)', 'Calculation helper (optional)'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          ]),
          const SizedBox(height: 6),
          Text(rt('اضرب سعر الكيلو من القوت الغالب في بلدك (كالأرز أو القمح أو التمر) في وزن الصاع المعتمد لدى جهتك.', 'Multiply the price per kg of your local staple (rice, wheat, dates) by the sa\' weight used by your authority.'),
              style: TextStyle(color: c.sub, fontSize: 12.5, height: 1.6)),
          const SizedBox(height: 12),
          _numField(_price, 'price', rt('سعر الكيلو', 'Price per kg'), Icons.sell_rounded, suffix: code.isEmpty ? null : code),
          Text(rt('وزن الصاع (كجم)', 'Sa\' weight (kg)'), style: TextStyle(color: c.sub, fontSize: 12.5)),
          Wrap(spacing: 8, children: [
            for (final w in [2.0, 2.5, 3.0])
              ChoiceChip(
                showCheckmark: false,
                selected: saa == w,
                label: Text(arNum(_fmt(w)), style: TextStyle(fontWeight: FontWeight.w800, color: saa == w ? (c.dark ? kGold : kGreen) : c.sub)),
                selectedColor: kGold.withValues(alpha: c.dark ? .2 : .26),
                backgroundColor: c.card,
                side: BorderSide(color: saa == w ? kGold : c.border),
                onSelected: widget.readOnly ? null : (_) => _save('saa', w),
              ),
          ]),
          if (suggested > 0) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(rt('القيمة المقترحة: ${arNum(suggested.toStringAsFixed(2))} ${code}', 'Suggested value: ${suggested.toStringAsFixed(2)} $code'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w900))),
              TextButton(
                onPressed: widget.readOnly
                    ? null
                    : () {
                        _value.text = _fmt(suggested);
                        _save('value', double.parse(suggested.toStringAsFixed(2)));
                      },
                child: Text(rt('استخدمها', 'Use it'), style: TextStyle(color: c.gold, fontWeight: FontWeight.w800)),
              ),
            ]),
          ],
        ]),
      ),
      RCard(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [kRamadanDeep, kRamadanMid]),
        child: Column(children: [
          Text(rt('المجموع', 'Total'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(child: Text(totalText, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kGold))),
        ]),
      ),
      Row(children: [
        Expanded(
          child: RGhostButton(
            icon: Icons.copy_rounded,
            label: rt('نسخ', 'Copy'),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: summary));
              if (mounted) toast(context, rt('تم نسخ النتيجة', 'Result copied'));
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: RGhostButton(icon: Icons.share_rounded, label: rt('مشاركة', 'Share'), onTap: () => Share.share('$summary\n— ${AppLocale.tr('نور الإسلام')}'))),
      ]),
      RCard(
        highlight: paid,
        child: Row(children: [
          const RIconBadge(Icons.verified_rounded, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(rt('أخرجتُ زكاة الفطر', 'I have paid Zakat al-Fitr'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          Switch(
            value: paid,
            thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGold : c.sub),
            trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kGreen : c.track),
            onChanged: widget.readOnly
                ? null
                : (_) async {
                    await _data.toggle('paid', 1);
                    if (mounted) setState(() {});
                  },
          ),
        ]),
      ),
    ]);
  }
}

// ───────────────────────── الإمساكية ─────────────────────────
