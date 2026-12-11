import 'dart:async';
import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hijri/hijri_calendar.dart';
import 'services.dart';
import 'locale.dart';
import 'ui.dart';
import 'home_page.dart';
import 'quran_page.dart';
import 'azkar_page.dart';
import 'prayer_page.dart';
import 'more_page.dart';

Future<void> main() async {
  // Run Flutter before waiting for any platform plugin. Android keeps its
  // native launch screen visible until runApp(), so no plugin call belongs
  // before this point.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NurApp());
}

bool _platformServicesStarted = false;
bool _prayerListenerRegistered = false;

Future<void> _initializeAppData() async {
  await Store.init().timeout(
    const Duration(seconds: 20),
    onTimeout: () => throw TimeoutException('انتهت مهلة تهيئة التخزين'),
  );
  await AppLocale.init(Store.p).timeout(
    const Duration(seconds: 5),
    onTimeout: () => throw TimeoutException('انتهت مهلة تحميل اللغة'),
  );
  Loc.load();
  HijriCalendar.setLocal('ar');

  if (!_prayerListenerRegistered) {
    Store.prayerTick.addListener(() {
      unawaited(Notifs.refresh().catchError((_) {}));
    });
    _prayerListenerRegistered = true;
  }
}

Future<void> _initializePlatformServices() async {
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.nurislam.audio',
      androidNotificationChannelName: 'تلاوة القرآن الكريم',
      androidNotificationOngoing: true,
    ).timeout(const Duration(seconds: 12));
  } catch (_) {
    // The app remains usable if background audio setup is unavailable.
  }

  try {
    await Notifs.init().timeout(const Duration(seconds: 12));
  } catch (_) {
    // Notification setup is optional for the initial app launch.
  }

  try {
    await Workmanager().initialize(
      prayerRefreshDispatcher,
      isInDebugMode: false,
    ).timeout(const Duration(seconds: 12));
    await Workmanager().registerPeriodicTask(
      'weekly-prayer-refresh',
      'weeklyPrayerRefresh',
      frequency: const Duration(days: 7),
      constraints: Constraints(networkType: NetworkType.connected),
    ).timeout(const Duration(seconds: 12));
  } catch (_) {
    // A failed background scheduler must not block or close the foreground app.
  }

  try {
    await Notifs.refresh().timeout(const Duration(seconds: 15));
  } catch (_) {
    // Notifications can be refreshed later from the app settings/screens.
  }
}

ThemeData buildTheme(bool dark) {
  final surface = dark ? const Color(0xFF182720) : Colors.white;
  final background = dark ? const Color(0xFF0B1511) : kCanvas;
  final foreground = dark ? const Color(0xFFEAF2EC) : kInk;
  final cs = ColorScheme.fromSeed(
    seedColor: kGreen,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? kGreenLight : kGreen,
    secondary: kGold,
    surface: surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: background,
    fontFamily: null,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: background,
      foregroundColor: foreground,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w800),
    ),
    dividerTheme: DividerThemeData(color: dark ? Colors.white12 : const Color(0xFFE7ECE7), thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF111E18) : const Color(0xFFEDF2ED),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: TextStyle(color: foreground.withValues(alpha: .48), fontSize: 13),
      prefixIconColor: dark ? kGreenLight : kGreen,
      suffixIconColor: dark ? kGreenLight : kGreen,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide(color: dark ? Colors.white10 : const Color(0xFFE0E8E1))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide(color: dark ? kGreenLight : kGreen, width: 1.5)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: dark ? kGreenLight : kGreen,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    textTheme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light).textTheme.apply(
      bodyColor: foreground,
      displayColor: foreground,
    ).copyWith(
      titleLarge: TextStyle(color: foreground, fontSize: 21, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(color: foreground, fontSize: 14, height: 1.55),
    ),
    cardTheme: CardThemeData(color: surface, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: dark ? kGreenLight : kGreen,
      foregroundColor: dark ? const Color(0xFF092018) : Colors.white,
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    )),
    iconTheme: IconThemeData(size: 24, color: dark ? kGreenLight : kGreen),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        iconSize: const WidgetStatePropertyAll(23.0),
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        overlayColor: WidgetStatePropertyAll(kGold.withValues(alpha: .16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: surface,
      indicatorColor: dark ? kGold.withValues(alpha: .18) : kGreen.withValues(alpha: .09),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((s) {
        final sel = s.contains(WidgetState.selected);
        return IconThemeData(size: sel ? 25 : 23, color: sel ? (dark ? kGold : kGreen) : (dark ? Colors.white54 : const Color(0xFF819087)));
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
        fontSize: 11,
        fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
        color: s.contains(WidgetState.selected) ? (dark ? kGold : kGreen) : (dark ? Colors.white54 : const Color(0xFF819087)),
      )),
    ),
  );
}

class NurApp extends StatelessWidget {
  const NurApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocale.locale,
      builder: (_, locale, __) => ValueListenableBuilder<bool>(
        valueListenable: Store.dark,
        builder: (_, d, __) => MaterialApp(
          title: 'Noor Islam',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: [Locale('ar'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(false),
          darkTheme: buildTheme(true),
          themeMode: d ? ThemeMode.dark : ThemeMode.light,
          home: const StartupGate(),
        ),
      ),
    );
  }
}


class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool _loading = true;
  bool _ready = false;
  String? _error;
  String _stage = 'تهيئة التطبيق...';
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  Future<void> _start() async {
    final currentAttempt = ++_attempt;
    if (mounted) {
      setState(() {
        _loading = true;
        _ready = false;
        _error = null;
        _stage = 'تهيئة التخزين واللغة...';
      });
    }

    try {
      await _initializeAppData();
      if (!mounted || currentAttempt != _attempt) return;
      setState(() {
        _loading = false;
        _ready = true;
        _error = null;
      });

      // Audio, notifications and WorkManager are optional. They start only
      // after the main interface is visible and cannot hold up app startup.
      if (!_platformServicesStarted) {
        _platformServicesStarted = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_initializePlatformServices());
        });
      }
    } catch (error, stackTrace) {
      debugPrint('App startup failed: $error\n$stackTrace');
      if (!mounted || currentAttempt != _attempt) return;
      setState(() {
        _loading = false;
        _ready = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const Shell();

    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(Icons.menu_book_rounded, size: 40, color: colors.primary),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'نور الإسلام',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    if (_loading) ...[
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_stage, textAlign: TextAlign.center),
                    ] else ...[
                      const Icon(Icons.error_outline_rounded, size: 34, color: Colors.redAccent),
                      const SizedBox(height: 12),
                      const Text(
                        'تعذّر تجهيز التطبيق. لم يتم إغلاقه؛ أعد المحاولة.',
                        textAlign: TextAlign.center,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          _error!,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _start,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  final _seen = <int>{0};

  void _go(int i) => setState(() {
        _i = i;
        _seen.add(i);
      });

  Widget _page(int i) {
    switch (i) {
      case 0:
        return HomePage(onGo: _go);
      case 1:
        return const QuranPage();
      case 2:
        return const AzkarPage();
      case 3:
        return const PrayerPage();
      default:
        return const MorePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: List.generate(5, (i) => _seen.contains(i) ? _page(i) : const SizedBox.shrink()),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: .65))),
        ),
        child: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: _go,
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: AppLocale.tr('الرئيسية')),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(AppIcons.quran), label: AppLocale.tr('القرآن')),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(AppIcons.azkar), label: AppLocale.tr('الأذكار')),
          NavigationDestination(icon: Icon(Icons.schedule_outlined), selectedIcon: Icon(AppIcons.prayer), label: AppLocale.tr('الصلاة')),
          NavigationDestination(icon: Icon(Icons.apps_outlined), selectedIcon: Icon(Icons.apps_rounded), label: AppLocale.tr('المزيد')),
        ],
      ),
      ),
    );
  }
}
