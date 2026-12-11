import 'services.dart';

/// وضع المطور: إما نسخة مبنية بـ --dart-define=DEV=true، أو مفعّل من الإعدادات
/// بالضغط 7 مرات على رقم الإصدار. يفتح كل المحتوى المقفل.
const kDevBuild = bool.fromEnvironment('DEV');
bool get kDevMode => kDevBuild || (Store.p.getBool('devMode') ?? false);

/// يُفعَّل أثناء البناء فقط إذا وُجد ملف native/res/raw/adhan.* (صوت الأذان).
const kAdhan = bool.fromEnvironment('ADHAN');
