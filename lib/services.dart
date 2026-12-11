import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'dev.dart';
import 'package:hijri/hijri_calendar.dart';
import 'locale.dart';
import 'reminders.dart';
import 'places.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

// ───────────────────────── التخزين المحلي ─────────────────────────
class Store {
  static late SharedPreferences p;
  static late Directory dir;
  static final dark = ValueNotifier<bool>(false);
  static final fontSize = ValueNotifier<double>(26);
  static final favTick = ValueNotifier<int>(0);
  static final prayerTick = ValueNotifier<int>(0);

  static Future<void> init() async {
    p = await SharedPreferences.getInstance();
    try {
      dir = await getApplicationDocumentsDirectory();
    } catch (_) {
      dir = Directory.systemTemp;
    }
    dark.value = p.getBool('dark') ?? false;
    fontSize.value = p.getDouble('fs') ?? 26;
  }

  static int methodForCountry(String code) => const {
        'MA': 21, 'DZ': 19, 'TN': 18, 'JO': 23, 'SA': 4, 'AE': 16, 'KW': 9, 'QA': 10,
        'BH': 8, 'OM': 8, 'EG': 5, 'TR': 13, 'PK': 1, 'IN': 1, 'BD': 1, 'MY': 17,
        'ID': 20, 'SG': 11, 'FR': 12, 'RU': 14, 'PT': 22, 'US': 2, 'CA': 2, 'IR': 7,
        'GB': 3, 'DE': 3, 'ES': 3, 'AU': 3, 'LY': 3, 'SD': 3, 'MR': 3, 'NG': 3, 'SN': 3,
      }[code] ?? 3;
  static int get method => p.getInt('method') ?? methodForCountry(p.getString('location_country') ?? 'MA');
  /// اختيار المستخدم اليدوي: يُعلَّم أن الطريقة يدوية فلا يكتب عليها GPS أو تغيير الدولة.
  static set method(int v) {
    p.setBool('method_manual', true);
    p.setInt('method', v);
    prayerTick.value++;
  }
  static bool get methodManual => p.getBool('method_manual') ?? false;
  /// يعيد الطريقة إلى الوضع التلقائي (حسب الدولة).
  static Future<void> useAutoMethod(String country) async {
    await p.setBool('method_manual', false);
    await p.setInt('method', methodForCountry(country));
    prayerTick.value++;
  }
  /// يضبط الطريقة تلقائيًا حسب الدولة إلا إذا اختار المستخدم طريقة بنفسه.
  static Future<void> applyAutoMethod(String country) async {
    if (methodManual) return;
    await p.setInt('method', methodForCountry(country));
  }
  static String get reciter => p.getString('reciter') ?? 'ar.alafasy';
  static set reciter(String v) => p.setString('reciter', v);
  static bool get nPrayer => p.getBool('nPrayer') ?? true;
  static set nPrayer(bool v) => p.setBool('nPrayer', v);
  static bool get western => p.getBool('west') ?? false;
  static set western(bool v) => p.setBool('west', v);
  static bool get adhan => p.getBool('adhan') ?? true;
  static set adhan(bool v) => p.setBool('adhan', v);
  static bool get nAzkar => p.getBool('nAzkar') ?? false;
  static set nAzkar(bool v) => p.setBool('nAzkar', v);

  static List<Map<String, dynamic>> get favs {
    final s = p.getString('favs');
    if (s == null) return [];
    try {
      return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static bool isFav(String id) => favs.any((f) => f['id'] == id);

  static Future<void> toggleFav(String id, String text, String src) async {
    final l = favs;
    final i = l.indexWhere((f) => f['id'] == id);
    if (i >= 0) {
      l.removeAt(i);
    } else {
      l.insert(0, {'id': id, 'text': text, 'src': src});
    }
    await p.setString('favs', jsonEncode(l));
    favTick.value++;
  }
}

// ───────────────────────── الشبكة + التخزين المؤقت للعمل دون إنترنت ─────────────────────────
class Net {
  static const _h = {'User-Agent': 'NurIslamApp/1.0 (Flutter)'};

  static String _k(String s) {
    var h = 2166136261;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 16777619) & 0xFFFFFFFF;
    }
    return '${h.toRadixString(16)}_${s.length}';
  }

  static File _f(String url) => File('${Store.dir.path}/c_${_k(url)}.json');

  static Future<String> text(String url, {bool cacheFirst = false, bool forceRefresh = false}) async {
    final f = _f(url);
    if (cacheFirst && !forceRefresh && await f.exists()) {
      try {
        return await f.readAsString();
      } catch (_) {
        try { await f.delete(); } catch (_) {}
      }
    }
    try {
      final r = await http.get(Uri.parse(url), headers: _h).timeout(const Duration(seconds: 25));
      if (r.statusCode == 200) {
        final b = utf8.decode(r.bodyBytes);
        try {
          final tmp = File('${f.path}.tmp');
          await tmp.writeAsString(b, flush: true);
          if (await f.exists()) await f.delete();
          await tmp.rename(f.path);
        } catch (_) {
          try { final tmp = File('${f.path}.tmp'); if (await tmp.exists()) await tmp.delete(); } catch (_) {}
        }
        return b;
      }
      throw HttpException('HTTP ${r.statusCode}');
    } catch (e) {
      if (!forceRefresh && await f.exists()) {
        try { return await f.readAsString(); } catch (_) {}
      }
      rethrow;
    }
  }

  static Future<dynamic> json(String url, {bool cacheFirst = false}) async {
    final f = _f(url);
    try {
      return jsonDecode(await text(url, cacheFirst: cacheFirst));
    } on FormatException {
      // A truncated/invalid cached response must not poison all future loads.
      try { if (await f.exists()) await f.delete(); } catch (_) {}
      return jsonDecode(await text(url, forceRefresh: true));
    }
  }
}

// ───────────────────────── القرآن (api.alquran.cloud) ─────────────────────────
Map<String, String> get reciters => AppLocale.isEnglish ? {
  'ar.alafasy': 'Mishary Alafasy', 'ar.abdulbasitmurattal': 'Abdul Basit (Murattal)',
  'ar.abdurrahmaansudais': 'Abdurrahman Al-Sudais', 'ar.husary': 'Mahmoud Khalil Al-Husary',
  'ar.minshawi': 'Mohamed Siddiq Al-Minshawi', 'ar.shaatree': 'Abu Bakr Al-Shatri',
  'ar.hudhaify': 'Ali Al-Hudhaify', 'ar.mahermuaiqly': 'Maher Al-Muaiqly',
} : {
  'ar.alafasy': 'مشاري العفاسي',
  'ar.abdulbasitmurattal': 'عبد الباسط عبد الصمد (مرتل)',
  'ar.abdurrahmaansudais': 'عبد الرحمن السديس',
  'ar.husary': 'محمود خليل الحصري',
  'ar.minshawi': 'محمد صديق المنشاوي',
  'ar.shaatree': 'أبو بكر الشاطري',
  'ar.hudhaify': 'علي الحذيفي',
  'ar.mahermuaiqly': 'ماهر المعيقلي',
};

class Quran {
  static const base = 'https://api.alquran.cloud/v1';
  static final _dia = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');

  static Future<List<dynamic>> surahs() async =>
      (await Net.json('$base/surah', cacheFirst: true))['data'] as List<dynamic>;

  static Future<List<dynamic>> surah(int n) async =>
      (await Net.json('$base/surah/$n/editions/quran-uthmani,ar.muyassar,en.sahih', cacheFirst: true))['data'] as List<dynamic>;

  static Future<Map> ayah(int n) async =>
      (await Net.json('$base/ayah/$n/quran-uthmani', cacheFirst: true))['data'] as Map;

  static Future<Map<String, dynamic>> page(int n) async =>
      (await Net.json('$base/page/$n/quran-uthmani', cacheFirst: true))['data'] as Map<String, dynamic>;

  static Future<void> downloadAll(void Function(int) onProg) async {
    for (var i = 1; i <= 114; i++) {
      await surah(i);
      onProg(i);
    }
  }

  static Future<List<dynamic>> search(String q) async {
    try {
      final r = await Net.json('$base/search/${Uri.encodeComponent(q)}/all/quran-simple');
      final d = r['data'];
      if (d is Map && d['matches'] is List) return d['matches'] as List<dynamic>;
      return [];
    } on HttpException catch (e) {
      if (e.message.contains('404')) return [];
      rethrow;
    }
  }

  static bool _isBasmala(String w) => w.replaceAll(_dia, '').replaceAll('ٱ', 'ا') == 'بسم';

  static String basmala(String t) {
    final w = t.trim().split(RegExp(r'\s+'));
    if (w.length > 4 && _isBasmala(w.first)) return w.take(4).join(' ');
    return '';
  }

  static String clean(String t, int surah, int inSurah) {
    if (inSurah != 1 || surah == 1 || surah == 9) return t.trim();
    final w = t.trim().split(RegExp(r'\s+'));
    if (w.length > 4 && _isBasmala(w.first)) return w.sublist(4).join(' ');
    return t.trim();
  }
}

// ───────────────────────── الأذكار (حصن المسلم - hisnmuslim.com) ─────────────────────────
class Azkar {
  static Future<List<Map<String, dynamic>>> cats() async {
    final j = await Net.json('https://www.hisnmuslim.com/api/ar/husn_ar.json', cacheFirst: true);
    final l = (j as Map).values.first as List;
    return l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> items(int id) async {
    final j = await Net.json('https://www.hisnmuslim.com/api/ar/$id.json', cacheFirst: true);
    final l = (j as Map).values.first as List;
    return l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}

// ───────────────────────── الحديث (hadith-api عبر jsDelivr) ─────────────────────────
Map<String, dynamic> _decode(String s) => jsonDecode(s) as Map<String, dynamic>;

class HadithApi {
  static const base = 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';
  static const editions = {
    'ara-bukhari': 'صحيح البخاري',
    'ara-muslim': 'صحيح مسلم',
    'ara-nawawi': 'الأربعون النووية',
    'ara-qudsi': 'الأحاديث القدسية',
  };
  static final _mem = <String, Map<String, dynamic>>{};
  static final _searchText = <String, List<String>>{};
  static final _diacritics = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');

  static String normalize(String value) => value
      .replaceAll(_diacritics, '')
      .replaceAll('ٱ', 'ا').replaceAll('أ', 'ا').replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');

  static Future<Map<String, dynamic>> load(String ed) async {
    if (_mem.containsKey(ed)) return _mem[ed]!;
    final s = await Net.text('$base/$ed.min.json', cacheFirst: true);
    final m = await compute(_decode, s);
    final hadiths = (m['hadiths'] as List).cast<Map>();
    final index = await compute(_buildHadithIndex, hadiths.map((h) => '${h['text'] ?? ''}').toList());
    _mem[ed] = m;
    _searchText[ed] = index;
    while (_mem.length > 4) {
      final first = _mem.keys.first;
      _mem.remove(first);
      _searchText.remove(first);
    }
    return m;
  }

  static List<String> _buildHadithIndex(List<String> values) => values.map(normalize).toList(growable: false);
  static List<int> search(String ed, String query, {int? section, required Map data}) {
    final index = _searchText[ed] ?? const <String>[];
    final all = (data['hadiths'] as List);
    final q = normalize(query.trim());
    final out = <int>[];
    for (var i = 0; i < all.length && i < index.length; i++) {
      if (section != null && bookOf(all[i] as Map) != '$section') continue;
      if (q.isEmpty || index[i].contains(q)) out.add(i);
    }
    return out;
  }

  static List<MapEntry<int, String>> sections(Map d) {
    final s = d['metadata']?['section'];
    if (s is! Map) return [];
    final out = <MapEntry<int, String>>[];
    s.forEach((k, v) {
      final n = int.tryParse('$k');
      final name = '$v'.trim();
      if (n != null && n > 0 && name.isNotEmpty) out.add(MapEntry(n, name));
    });
    out.sort((a, b) => a.key.compareTo(b.key));
    return out;
  }

  static String bookOf(Map h) {
    try {
      return '${h['reference']['book']}';
    } catch (_) {
      return '';
    }
  }
}

// ───────────────────────── ويكيبيديا العربية (قصص الأنبياء والسيرة) ─────────────────────────
class Wiki {
  static Future<Map<String, String>> fetch(String q) async {
    final lang = AppLocale.isEnglish ? 'en' : 'ar';
    final query = AppLocale.tr(q);
    final url = 'https://$lang.wikipedia.org/w/api.php?action=query&format=json&prop=extracts&explaintext=1'
        '&exsectionformat=plain&generator=search&gsrsearch=${Uri.encodeQueryComponent(query)}&gsrlimit=1&redirects=1';
    final j = await Net.json(url, cacheFirst: true);
    final pages = j['query']?['pages'];
    if (pages is! Map || pages.isEmpty) throw Exception('no result');
    final pg = pages.values.first as Map;
    return {'title': '${pg['title']}', 'text': '${pg['extract'] ?? ''}'.trim()};
  }
}

// ───────────────────────── الموقع ─────────────────────────
class Loc {
  static double lat=31.6295, lon=-7.9811; static bool real=false;
  static String countryCode='MA', cityName='مراكش';
  static CountryOption get country => locationCountries.firstWhere((c)=>c.code==countryCode,orElse:()=>locationCountries.first);
  static void load() {
    countryCode=Store.p.getString('location_country')??'MA';
    cityName=Store.p.getString('location_city')??'مراكش';
    final a=Store.p.getDouble('lat'), b=Store.p.getDouble('lon');
    if(a!=null && b!=null){lat=a;lon=b;real=true;} else {
      final c=country.cities.firstWhere((x)=>x.name==cityName,orElse:()=>country.cities.first); lat=c.lat;lon=c.lon;
    }
  }
  static bool get isGps => cityName == 'موقع GPS' || cityName == 'GPS location';
  static String get label => (cityName == 'موقع GPS' || cityName == 'GPS location')
      ? AppLocale.tr('تم تحديد الموقع عبر GPS')
      : AppLocale.isEnglish ? '${AppLocale.cityName(cityName)}, ${AppLocale.countryName(country.name)}' : '$cityName، ${country.name}';
  static Future<void> selectCountry(String code) async {
    final c=locationCountries.firstWhere((x)=>x.code==code,orElse:()=>locationCountries.first);
    countryCode=c.code; await Store.applyAutoMethod(c.code); cityName=c.cities.first.name; lat=c.cities.first.lat; lon=c.cities.first.lon; real=true;
    await Store.p.setString('location_country',countryCode); await Store.p.setString('location_city',cityName);
    await Store.p.setDouble('lat',lat); await Store.p.setDouble('lon',lon);
    Store.prayerTick.value++;
  }
  static Future<void> selectCity(String name) async {
    final c=country.cities.firstWhere((x)=>x.name==name,orElse:()=>country.cities.first);
    cityName=c.name;lat=c.lat;lon=c.lon;real=true;
    await Store.p.setString('location_city',cityName); await Store.p.setDouble('lat',lat); await Store.p.setDouble('lon',lon);
    Store.prayerTick.value++;
  }
  static Future<String?> detect() async {
    try {
      if(!await Geolocator.isLocationServiceEnabled()) return AppLocale.tr('خدمة الموقع (GPS) متوقفة. فعّلها ثم أعد المحاولة.');
      var perm=await Geolocator.checkPermission(); if(perm==LocationPermission.denied) perm=await Geolocator.requestPermission();
      if(perm==LocationPermission.denied || perm==LocationPermission.deniedForever) return AppLocale.tr('لم يُمنح إذن الموقع. يمكنك منحه من إعدادات الجهاز.');
      final pos=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.low,timeLimit:Duration(seconds:25)));
      lat=pos.latitude;lon=pos.longitude;real=true;cityName=AppLocale.isEnglish?'GPS location':'موقع GPS';
      // Resolve the GPS country so the calculation method follows the user's
      // actual country, while retaining the exact GPS coordinates for timings.
      try {
        final marks = await placemarkFromCoordinates(lat, lon);
        final detectedCode = marks.isNotEmpty ? marks.first.isoCountryCode?.toUpperCase() : null;
        if (detectedCode != null && detectedCode.length == 2) {
          // لا نحفظ الدولة كدولة معروضة إلا إذا كانت ضمن قائمة التطبيق،
          // وإلا عادت الواجهة إلى أول دولة في القائمة.
          if (locationCountries.any((c) => c.code == detectedCode)) {
            countryCode = detectedCode;
            await Store.p.setString('location_country', detectedCode);
          }
          // يحترم اختيار المستخدم اليدوي لطريقة الحساب.
          await Store.applyAutoMethod(detectedCode);
        }
      } catch (_) {
        // GPS coordinates remain usable; keep the previously selected method
        // if reverse geocoding is unavailable or offline.
      }
      await Store.p.setDouble('lat',lat);await Store.p.setDouble('lon',lon);await Store.p.setString('location_city',cityName);
      Store.prayerTick.value++;return null;
    } catch(_){return AppLocale.tr('تعذّر تحديد الموقع.');}
  }
}

double qiblaBearing(double lat, double lon) {
  double r(double d) => d * math.pi / 180;
  final dl = r(39.8262 - lon), p1 = r(lat), p2 = r(21.4225);
  final y = math.sin(dl) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

// ───────────────────────── مواقيت الصلاة (Aladhan API) ─────────────────────────
Map<String, String> get prayerNames => AppLocale.isEnglish ? {
  'Fajr': 'Fajr', 'Sunrise': 'Sunrise', 'Dhuhr': 'Dhuhr', 'Asr': 'Asr', 'Maghrib': 'Maghrib', 'Isha': 'Isha',
} : {
  'Fajr': 'الفجر',
  'Sunrise': 'الشروق',
  'Dhuhr': 'الظهر',
  'Asr': 'العصر',
  'Maghrib': 'المغرب',
  'Isha': 'العشاء',
};
const prayerOrder = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
Map<int, String> get methods => AppLocale.isEnglish ? {
  3: 'Muslim World League', 4: 'Umm al-Qura University (Makkah)',
  5: 'Egyptian General Authority of Survey', 1: 'University of Islamic Sciences, Karachi',
  2: 'North America (ISNA)', 8: 'Gulf Region', 9: 'Kuwait', 10: 'Qatar', 16: 'Dubai',
  21: 'Morocco (Ministry of Habous)', 19: 'Algeria', 18: 'Tunisia', 23: 'Jordan',
  13: 'Presidency of Religious Affairs, Türkiye', 7: 'Tehran (Univ. of Geophysics)',
  0: 'Shia Ithna-Ashari (Jafari)', 17: 'Malaysia (JAKIM)', 20: 'Indonesia (Kemenag)',
  11: 'Singapore (MUIS)', 12: 'France (UOIF)', 14: 'Russia (Spiritual Administration)',
  22: 'Portugal (Lisbon)', 15: 'Moonsighting Committee',
} : {
  3: 'رابطة العالم الإسلامي',
  4: 'جامعة أم القرى (مكة)',
  5: 'الهيئة المصرية العامة للمساحة',
  1: 'جامعة العلوم الإسلامية - كراتشي',
  2: 'أمريكا الشمالية (ISNA)',
  8: 'منطقة الخليج',
  9: 'الكويت',
  10: 'قطر',
  16: 'دبي',
  21: 'المغرب (وزارة الأوقاف والشؤون الإسلامية)',
  19: 'الجزائر',
  18: 'تونس',
  23: 'الأردن',
  13: 'رئاسة الشؤون الدينية - تركيا',
  7: 'طهران (معهد الجيوفيزياء)',
  0: 'الشيعة الاثنا عشرية (الجعفري)',
  17: 'ماليزيا (جاكيم)',
  20: 'إندونيسيا (وزارة الشؤون الدينية)',
  11: 'سنغافورة (MUIS)',
  12: 'فرنسا (UOIF)',
  14: 'روسيا (الإدارة الدينية)',
  22: 'البرتغال (لشبونة)',
  15: 'لجنة رؤية الهلال (Moonsighting)',
};

/// قائمة الطرق مع خيار "تلقائي" (المفتاح -1).
Map<int, String> get methodsWithAuto => {
  -1: AppLocale.isEnglish ? 'Automatic (by country)' : 'تلقائي (حسب الدولة)',
  ...methods,
};

class PrayerDay {
  final DateTime date;
  final Map<String, DateTime> t;
  PrayerDay(this.date, this.t);
}

class Prayer {
  static bool _tzReady = false;
  static void _ensureTz() {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    _tzReady = true;
  }

  static Future<List<PrayerDay>> days() async {
    _ensureTz(); // قاعدة المناطق الزمنية قد لا تكون جاهزة بعد عند أول فتح
    final now = DateTime.now();
    // Include the adjacent city-local date because the selected city may be
    // on the previous/next calendar day relative to the device timezone.
    final start = now.subtract(const Duration(days: 1));
    final end = now.add(const Duration(days: 8));
    final months = <String>{'${start.year}/${start.month}', '${end.year}/${end.month}'};
    final out = <PrayerDay>[];
    DateTime? cityToday;
    Object? lastErr;
    for (final m in months) {
      try {
        final url = 'https://api.aladhan.com/v1/calendar/$m?latitude=${Loc.lat.toStringAsFixed(3)}'
            '&longitude=${Loc.lon.toStringAsFixed(3)}&method=${Store.method}';
        final j = await Net.json(url);
        final data = j['data'];
        if (data is! List || data.isEmpty) throw FormatException('Aladhan returned no calendar days');
        final firstDay = data.first;
        final meta = firstDay is Map ? firstDay['meta'] : null;
        final zoneName = meta is Map ? '${meta['timezone'] ?? ''}' : '';
        if (zoneName.isEmpty) throw FormatException('Aladhan response has no timezone');
        final cityZone = tz.getLocation(zoneName);
        final cityNow = tz.TZDateTime.now(cityZone);
        cityToday = DateTime(cityNow.year, cityNow.month, cityNow.day);
        await Store.p.setString('selected_city_timezone', zoneName);
        for (final d in (j['data'] as List)) {
          final g = '${d['date']['gregorian']['date']}'.split('-');
          final cityDate = DateTime(int.parse(g[2]), int.parse(g[1]), int.parse(g[0]));
          final tm = <String, DateTime>{};
          for (final k in prayerNames.keys) {
            final mt = RegExp(r'(\d{1,2}):(\d{2})').firstMatch('${d['timings'][k]}');
            if (mt != null) {
              // Aladhan returns wall-clock time in the selected city's timezone.
              // Convert that wall time to an instant, then to the device's local time.
              tm[k] = tz.TZDateTime(cityZone, cityDate.year, cityDate.month, cityDate.day,
                  int.parse(mt.group(1)!), int.parse(mt.group(2)!)).toLocal();
            }
          }
          // Keep the calendar date in the selected city's calendar; prayer
          // instants above are already converted to the device timezone.
          out.add(PrayerDay(cityDate, tm));
        }
      } catch (e) {
        lastErr = e;
      }
    }
    if (out.isEmpty) throw lastErr ?? Exception('no data');
    out.sort((a, b) => a.date.compareTo(b.date));
    final today = cityToday ?? DateTime(now.year, now.month, now.day);
    return out.where((d) => !d.date.isBefore(today)).toList();
  }

  static DateTime todayDate() {
    final zoneName = Store.p.getString('selected_city_timezone');
    if (zoneName != null) {
      try {
        final cityNow = tz.TZDateTime.now(tz.getLocation(zoneName));
        return DateTime(cityNow.year, cityNow.month, cityNow.day);
      } catch (_) {}
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static MapEntry<String, DateTime>? next(List<PrayerDay> ds, DateTime now) {
    MapEntry<String, DateTime>? best;
    for (final d in ds) {
      for (final k in prayerOrder) {
        final t = d.t[k];
        if (t != null && t.isAfter(now) && (best == null || t.isBefore(best.value))) best = MapEntry(k, t);
      }
    }
    return best;
  }
}

// ───────────────────────── الإشعارات ─────────────────────────
class Notifs {
  static final FlutterLocalNotificationsPlugin p = FlutterLocalNotificationsPlugin();
  static String? lastError;
  static Future<void> _chain = Future.value();

  static AndroidFlutterLocalNotificationsPlugin? get _a =>
      p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      // Store the Android device timezone so background workers can schedule alarms
      // without depending on an Activity or a foreground MethodChannel.
      try {
        final id = await const MethodChannel('nur/timezone').invokeMethod<String>('getTimeZoneId');
        if (id != null && id.isNotEmpty) await Store.p.setString('device_timezone_id', id);
      } catch (_) {}
      final zoneId = Store.p.getString('device_timezone_id') ?? 'UTC';
      try { tz.setLocalLocation(tz.getLocation(zoneId)); } catch (_) { tz.setLocalLocation(tz.UTC); }
      await p.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      final a = _a;
      await a?.createNotificationChannel(const AndroidNotificationChannel(
        'prayer_v2',
        'مواقيت الصلاة',
        description: 'تنبيه دخول وقت الصلاة',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ));
      if (kAdhan) {
        await a?.createNotificationChannel(const AndroidNotificationChannel(
          'adhan_v1',
          'الأذان',
          description: 'صوت الأذان عند دخول وقت الصلاة',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('adhan'),
          enableVibration: true,
        ));
      }
      await a?.createNotificationChannel(AndroidNotificationChannel(
        'azkar_v2',
        'التذكير بالأذكار',
        description: AppLocale.tr('تذكير بأذكار الصباح والمساء'),
        importance: Importance.high,
        playSound: true,
      ));
    } catch (e) {
      lastError = '$e';
    }
  }

  /// يطلب إذن الإشعارات والمنبّهات الدقيقة، ويعيد true إذا كانت الإشعارات مفعّلة.
  static Future<bool> ask() async {
    try {
      final a = _a;
      await a?.requestNotificationsPermission();
      try {
        if (await a?.canScheduleExactNotifications() == false) await a?.requestExactAlarmsPermission();
      } catch (_) {}
      return await a?.areNotificationsEnabled() ?? false;
    } catch (e) {
      lastError = '$e';
      return false;
    }
  }

  static NotificationDetails _det(String ch, String name) {
    final adhan = ch == 'adhan';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        adhan ? 'adhan_v1' : '${ch}_v2',
        name,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: adhan ? const RawResourceAndroidNotificationSound('adhan') : null,
        enableVibration: true,
        category: ch == 'prayer' || adhan ? AndroidNotificationCategory.alarm : null,
      ),
    );
  }

  static Future<bool> _one(int id, String title, String body, DateTime t, String ch, String name) async {
    final when = tz.TZDateTime.from(t, tz.local);
    for (final mode in [AndroidScheduleMode.exactAllowWhileIdle, AndroidScheduleMode.inexactAllowWhileIdle]) {
      try {
        await p.zonedSchedule(id, title, body, when, _det(ch, name),
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
        return true;
      } catch (e) {
        lastError = '$e';
      }
    }
    return false;
  }

  /// يعيد جدولة كل التذكيرات. بدون [days] تبقى تنبيهات المواقيت المجدولة سابقًا كما هي،
  /// وتُجدول التذكيرات ذات الوقت الثابت دون الحاجة إلى الإنترنت.
  /// جدولة السحور والإفطار اعتمادًا على الإمساكية المحلية المحفوظة.
  /// [times] تحتوي على أوقات اليوم نفسه، ولا تحتاج اتصالًا بالشبكة عند توفر cache.
  static Future<void> clearRamadanSchedule() {
    _chain = _chain.then((_) async {
      await _cancel(3000, 60);
      await Store.p.remove('ramTimingsCache');
    }).catchError((_) {});
    return _chain;
  }

  static Future<void> rescheduleRamadan(int year, List<Map<String, DateTime>> times) {
    _chain = _chain.then((_) async {
      try {
        await Store.p.setString('ramTimingsCache', jsonEncode({
          'year': year,
          'days': times.map((row) => row.map((key, value) => MapEntry(key, value.toIso8601String()))).toList(),
        }));
      } catch (_) {}
      await _cancel(3000, 60);
      if (!Reminders.ramadanSuhoor && !Reminders.ramadanIftar) return;
      final now = DateTime.now();
      for (var i = 0; i < times.length && i < 30; i++) {
        final row = times[i];
        final imsak = row['Imsak'];
        final maghrib = row['Maghrib'];
        if (Reminders.ramadanSuhoor) {
          final custom = Reminders.ramadanSuhoorTime;
          final base = imsak;
          final at = custom == null
              ? (base?.subtract(const Duration(minutes: 30)))
              : DateTime(base?.year ?? now.year, base?.month ?? now.month, (base?.day ?? now.day), custom ~/ 60, custom % 60);
          if (at != null && at.isAfter(now)) {
            await _one(3000 + i, AppLocale.isEnglish ? 'Suhoor reminder' : 'تذكير السحور', AppLocale.isEnglish ? 'Prepare for the end of suhoor' : 'استعد لانتهاء وقت السحور', at, 'azkar', _channelName('azkar'));
          }
        }
        if (Reminders.ramadanIftar) {
          final custom = Reminders.ramadanIftarTime;
          final at = custom == null
              ? maghrib
              : DateTime(maghrib?.year ?? now.year, maghrib?.month ?? now.month, (maghrib?.day ?? now.day), custom ~/ 60, custom % 60);
          if (at != null && at.isAfter(now)) {
            await _one(3030 + i, AppLocale.isEnglish ? 'Iftar time' : 'حان وقت الإفطار', AppLocale.isEnglish ? 'It is time to break your fast' : 'حان وقت الإفطار، تقبّل الله صيامكم', at, 'azkar', _channelName('azkar'));
          }
        }
      }
    }).catchError((_) {});
    return _chain;
  }

  static Future<void> reschedule([List<PrayerDay>? days]) {
    _chain = _chain.then((_) => _doResched(days)).catchError((_) {});
    return _chain;
  }

  /// يعيد الجدولة مع محاولة جلب المواقيت (من الشبكة أو المخزّن).
  static Future<void> refresh() async {
    await reschedule();
    try {
      await reschedule(await Prayer.days());
    } catch (_) {}
    // أعد جدولة تنبيهات رمضان من آخر إمساكية محفوظة دون طلب الشبكة.
    try {
      final raw = Store.p.getString('ramTimingsCache');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rows = (decoded['days'] as List).map((entry) {
          final m = Map<String, dynamic>.from(entry as Map);
          return <String, DateTime>{
            for (final key in ['Imsak', 'Fajr', 'Maghrib'])
              if (m[key] is String) key: DateTime.parse(m[key] as String),
          };
        }).toList();
        final year = (decoded['year'] as num).toInt();
        await rescheduleRamadan(year, rows);
      }
    } catch (e) {
      lastError = '$e';
    }
  }

  static Future<void> _cancel(int from, int count) async {
    for (var id = from; id < from + count; id++) {
      try {
        await p.cancel(id);
      } catch (_) {}
    }
  }

  // أرقام الإشعارات: 1-40 للصلوات، 1000-1015 للأذكار التلقائية، 2000+ للأوقات المحددة.
  static Future<void> _doResched(List<PrayerDay>? days) async {
    final now = DateTime.now();

    // التذكيرات ذات الوقت المحدد (30 يومًا قادمة)
    for (var r = 0; r < Reminders.ids.length; r++) {
      final id = Reminders.ids[r];
      final base = 2000 + r * 100;
      await _cancel(base, 30);
      final minutes = Reminders.time(id);
      if (!Reminders.on(id) || minutes == null) continue;
      for (var i = 0; i < 30; i++) {
        final t = DateTime(now.year, now.month, now.day + i, minutes ~/ 60, minutes % 60);
        if (id == 'tasks' && HijriCalendar.fromDate(t).hMonth != 9) continue;
        if (!t.isAfter(now) || (id == 'wird' && i == 0 && _wirdDone(now))) continue;
        final ch = id == 'morning' || id == 'evening' || id == 'tasks' ? 'azkar' : 'quran';
        await _one(base + i, Reminders.title(id), Reminders.body(id), t, ch, _channelName(ch));
      }
    }

    // إلغاء ما أُوقف حتى لو تعذّر جلب المواقيت
    if (!Store.nPrayer) await _cancel(1, 40);
    for (var i = 0; i < 2; i++) {
      final id = Reminders.ids[i];
      if (!Reminders.on(id) || Reminders.time(id) != null) {
        for (var d = 0; d < 8; d++) {
          await _cancel(1000 + d * 2 + i, 1);
        }
      }
    }
    if (days == null) return;
    await _pushWidget(days);

    await _cancel(1, 40);
    await _cancel(1000, 16);
    final list = days.take(8).toList();
    for (var d = 0; d < list.length; d++) {
      for (var j = 0; j < prayerOrder.length; j++) {
        final k = prayerOrder[j];
        final at = list[d].t[k];
        if (at == null || !Store.nPrayer || !Reminders.prayer(k)) continue;
        final before = Reminders.offset;
        final t = at.subtract(Duration(minutes: before));
        if (!t.isAfter(now)) continue;
        final name = prayerNames[k];
        final title = before == 0
            ? (AppLocale.isEnglish ? 'It is time for $name' : 'حان الآن وقت صلاة $name')
            : (AppLocale.isEnglish ? '$name in $before minutes' : 'بقي $before دقيقة على صلاة $name');
        final useAdhan = kAdhan && Store.adhan && before == 0;
        await _one(1 + d * 5 + j, title, AppLocale.isEnglish ? 'Come to prayer' : 'حيّ على الصلاة', t,
            useAdhan ? 'adhan' : 'prayer', _channelName(useAdhan ? 'adhan' : 'prayer'));
      }
      for (var i = 0; i < 2; i++) {
        final id = Reminders.ids[i];
        if (!Reminders.on(id) || Reminders.time(id) != null) continue;
        final t = list[d].t[i == 0 ? 'Fajr' : 'Asr']?.add(const Duration(minutes: 30));
        if (t != null && t.isAfter(now)) {
          await _one(1000 + d * 2 + i, Reminders.title(id), Reminders.body(id), t, 'azkar', _channelName('azkar'));
        }
      }
    }
  }

  /// يحفظ مواقيت الأيام القادمة ليقرأها ودجت الشاشة الرئيسية ثم يطلب تحديثه.
  static Future<void> _pushWidget(List<PrayerDay> days) async {
    try {
      final b = StringBuffer();
      for (final d in days.take(8)) {
        for (final k in prayerOrder) {
          final at = d.t[k];
          if (at == null) continue;
          if (b.isNotEmpty) b.write(';');
          b.write('${prayerNames[k]}|${at.millisecondsSinceEpoch}');
        }
      }
      await Store.p.setString('widget_prayers', b.toString());
      await Store.p.setString('widget_city', Loc.label);
      await const MethodChannel('nur/geo').invokeMethod('updateWidget');
    } catch (_) {}
  }

  static String _channelName(String ch) {
    if (ch == 'prayer') return AppLocale.tr('مواقيت الصلاة');
    if (ch == 'adhan') return AppLocale.isEnglish ? 'Adhan' : 'الأذان';
    if (ch == 'azkar') return AppLocale.tr('التذكير بالأذكار');
    return AppLocale.isEnglish ? 'Quran reminders' : 'تذكير القرآن والورد';
  }

  static bool _wirdDone(DateTime day) {
    final raw = Store.p.getString(
        'dailyChallenge_${day.year.toString().padLeft(4, '0')}${day.month.toString().padLeft(2, '0')}${day.day.toString().padLeft(2, '0')}');
    if (raw == null) return false;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return ((m['pages'] as num?) ?? 0) >= ((m['goal'] as num?) ?? 5);
    } catch (_) {
      return false;
    }
  }

  /// إشعار فوري + إشعار مجدول بعد 15 ثانية، ويعيد رسالة النتيجة.
  static Future<String> test() async {
    try {
      if (!await ask()) return AppLocale.tr('الإشعارات غير مفعّلة للتطبيق. فعّلها من إعدادات الجهاز.');
      await p.show(9999, AppLocale.tr('نور الإسلام'), AppLocale.tr('هذا إشعار تجريبي'), _det('prayer', 'مواقيت الصلاة'));
      final ok = await _one(9998, AppLocale.isEnglish ? 'Scheduled alert' : 'تنبيه مجدول', AppLocale.isEnglish ? 'The scheduled alert was delivered successfully' : 'وصل التنبيه المجدول بنجاح', DateTime.now().add(const Duration(seconds: 15)), 'prayer', AppLocale.tr('مواقيت الصلاة'));
      return ok
          ? AppLocale.isEnglish ? 'A notification was sent. A scheduled notification will arrive in a few seconds. Close the app to test it.' : 'أُرسل إشعار الآن، وسيصلك إشعار مجدول بعد ثوانٍ. أغلق التطبيق لتجربته.'
          : AppLocale.isEnglish ? 'Could not schedule: $lastError' : 'تعذّرت الجدولة: $lastError';
    } catch (e) {
      return AppLocale.isEnglish ? 'Could not send: $e' : 'تعذّر الإرسال: $e';
    }
  }
}


/// Weekly background refresh. WorkManager persists periodic work across device restarts.
@pragma('vm:entry-point')
void prayerRefreshDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await Store.init();
      Loc.load();
      await Notifs.init();
      await Notifs.refresh();
      return true;
    } catch (_) {
      return false;
    }
  });
}
