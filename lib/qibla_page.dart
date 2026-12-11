import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'locale.dart';
import 'services.dart';
import 'ui.dart';

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});
  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> with WidgetsBindingObserver {
  static const _geo = MethodChannel('nur/geo');
  final Stream<dynamic> _compass = const EventChannel('nur/compass').receiveBroadcastStream();
  double _declination = 0;
  bool _busy = false;
  bool _waitingSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDeclination();
    WidgetsBinding.instance.addPostFrameCallback((_) => _askLocation());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // تحديد الموقع تلقائيًا بعد العودة من إعدادات الجهاز
    if (state == AppLifecycleState.resumed && _waitingSettings) {
      _waitingSettings = false;
      _detect();
    }
  }

  /// نافذة تفعيل الموقع عند دخول القبلة (إذا كان متوقفًا أو غير محدد).
  Future<void> _askLocation() async {
    var serviceOn = false;
    var permission = LocationPermission.denied;
    try {
      serviceOn = await Geolocator.isLocationServiceEnabled();
      permission = await Geolocator.checkPermission();
    } catch (_) {}
    final allowed = permission == LocationPermission.always || permission == LocationPermission.whileInUse;
    if (!mounted || (Loc.real && serviceOn && allowed)) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.location_on_rounded, color: kGold, size: 36),
        title: Text(_t('تفعيل الموقع', 'Enable location')),
        content: Text(
          _t('لتحديد اتجاه القبلة بدقة، فعّل الموقع واسمح للتطبيق باستخدامه.',
              'To find the Qibla accurately, turn on location and allow the app to use it.'),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(AppLocale.tr('لاحقًا'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(_t('تفعيل', 'Enable'))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    if (!serviceOn) {
      _waitingSettings = await Geolocator.openLocationSettings();
    } else if (permission == LocationPermission.deniedForever) {
      _waitingSettings = await Geolocator.openAppSettings();
    } else {
      await _detect();
    }
  }

  /// الفرق بين الشمال المغناطيسي والشمال الحقيقي في موقعك.
  Future<void> _loadDeclination() async {
    try {
      final d = await _geo.invokeMethod<double>('declination', {'lat': Loc.lat, 'lon': Loc.lon});
      if (mounted) setState(() => _declination = d ?? 0);
    } catch (_) {}
  }

  Future<void> _detect() async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    final error = await Loc.detect();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      toast(context, error);
    } else {
      await _loadDeclination();
    }
  }

  String _t(String ar, String en) => AppLocale.isEnglish ? en : ar;

  Widget _letter(Alignment a, String s, [Color? color]) => Align(
        alignment: a,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(s, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
        ),
      );

  Widget _dial(double qibla, double heading, double size, bool aligned) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          Transform.rotate(
            angle: -heading * math.pi / 180,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: aligned ? kGreenLight : kGold, width: aligned ? 8 : 4),
              ),
              child: Stack(children: [
                _letter(Alignment.topCenter, _t('ش', 'N'), Colors.red),
                _letter(Alignment.bottomCenter, _t('ج', 'S')),
                _letter(Alignment.centerRight, _t('ق', 'E')),
                _letter(Alignment.centerLeft, _t('غ', 'W')),
              ]),
            ),
          ),
          Transform.rotate(
            angle: (qibla - heading) * math.pi / 180,
            child: Icon(Icons.navigation_rounded, size: size * .5, color: iconGreen(context)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final qibla = qiblaBearing(Loc.lat, Loc.lon);
    final size = math.min(300.0, MediaQuery.of(context).size.shortestSide * .75);
    final degrees = _t('زاوية القبلة: ${arNum(qibla.round())}° من الشمال', 'Qibla: ${arNum(qibla.round())}° from north');
    return Scaffold(
      appBar: AppBar(title: Text(AppLocale.tr('اتجاه القبلة'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          child: Row(children: [
            const Icon(Icons.location_on_rounded, color: kGold),
            const SizedBox(width: 8),
            Expanded(child: Text(Loc.label)),
            _busy
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : TextButton(onPressed: _detect, child: Text(AppLocale.tr('تحديث الموقع'))),
          ]),
        ),
        if (!Loc.real)
          Text(AppLocale.tr('حدّد موقعك أولًا لحساب اتجاه القبلة بدقة.'), textAlign: TextAlign.center)
        else
          StreamBuilder<dynamic>(
            stream: _compass,
            builder: (c, s) {
              if (s.hasError) {
                return Text(
                  '${_t('جهازك لا يحتوي على حساس بوصلة، أو تعذّرت قراءته.', 'Your device has no readable compass sensor.')}\n$degrees',
                  textAlign: TextAlign.center,
                );
              }
              final data = s.data;
              if (data is! List) {
                return Text(AppLocale.tr('جارٍ قراءة البوصلة…'), textAlign: TextAlign.center);
              }
              final heading = ((data[0] as num).toDouble() + _declination + 360) % 360;
              final aligned = (((qibla - heading + 540) % 360) - 180).abs() < 5;
              final weak = (data[1] as num) <= 1;
              return Column(children: [
                const SizedBox(height: 8),
                _dial(qibla, heading, size, aligned),
                const SizedBox(height: 16),
                Text(
                  aligned ? _t('أنت باتجاه القبلة ✓', 'You are facing the Qibla ✓') : degrees,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: aligned ? iconGreen(context) : null),
                ),
                if (weak)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _t('دقة البوصلة ضعيفة: حرّك الهاتف على شكل الرقم 8.', 'Low accuracy: move your phone in a figure 8.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.orange),
                    ),
                  ),
              ]);
            },
          ),
        const SizedBox(height: 16),
        Text(AppLocale.tr('ضع الهاتف أفقيًا وبعيدًا عن المعادن. السهم الأخضر يشير إلى القبلة.'),
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }
}
