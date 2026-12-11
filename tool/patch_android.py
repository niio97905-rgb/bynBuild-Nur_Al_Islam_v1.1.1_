import pathlib, re, sys, shutil

man = pathlib.Path('android/app/src/main/AndroidManifest.xml')
m = man.read_text(encoding='utf-8')
perms = ['INTERNET', 'ACCESS_COARSE_LOCATION', 'ACCESS_FINE_LOCATION', 'POST_NOTIFICATIONS',
         'RECEIVE_BOOT_COMPLETED', 'VIBRATE', 'SCHEDULE_EXACT_ALARM', 'WAKE_LOCK', 'FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_MEDIA_PLAYBACK']
block = ''.join(
    '    <uses-permission android:name="android.permission.%s"/>\n' % p
    for p in perms
    if 'android.permission.%s' % p not in m
)
if block:
    m = m.replace('<application', block + '    <application', 1)
m = re.sub(r'android:label="[^"]*"', 'android:label="نور الإسلام"', m, count=1)
recv = '''        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
'''
widget = '''        <receiver android:name=".PrayerWidget" android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/prayer_widget_info" />
        </receiver>
'''
audio = '''        <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true" tools:ignore="Instantiatable">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
'''
if 'xmlns:tools' not in m:
    m = m.replace('<manifest ', '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
if 'com.ryanheise.audioservice.AudioService' not in m:
    m = m.replace('</application>', audio + '    </application>', 1)
if 'PrayerWidget' not in m:
    m = m.replace('</application>', widget + '    </application>', 1)
if 'ScheduledNotificationReceiver' not in m:
    m = m.replace('</application>', recv + '    </application>', 1)
man.write_text(m, encoding='utf-8')

for name in ('build.gradle.kts', 'build.gradle'):
    f = pathlib.Path('android/app') / name
    if f.exists():
        break
else:
    sys.exit('android/app gradle file not found')
s = f.read_text(encoding='utf-8')
if 'compileOptions {' not in s:
    sys.exit('compileOptions not found')
if name.endswith('.kts'):
    if 'isCoreLibraryDesugaringEnabled' not in s:
        s = s.replace('compileOptions {', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 1)
    if 'coreLibraryDesugaring(' not in s:
        s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
else:
    if 'coreLibraryDesugaringEnabled true' not in s:
        s = s.replace('compileOptions {', 'compileOptions {\n        coreLibraryDesugaringEnabled true', 1)
    if 'coreLibraryDesugaring ' not in s:
        s += '\ndependencies {\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"\n}\n'
s = re.sub(r'ndkVersion\s*=?\s*flutter\.ndkVersion', 'ndkVersion = "27.0.12077973"', s)
if name.endswith('.kts'):
    if 'isMinifyEnabled = false' not in s:
        s += '\nandroid {\n    buildTypes {\n        getByName("release") {\n            isMinifyEnabled = false\n            isShrinkResources = false\n        }\n    }\n}\n'
else:
    if 'minifyEnabled false' not in s:
        s += '\nandroid {\n    buildTypes {\n        release {\n            minifyEnabled false\n            shrinkResources false\n        }\n    }\n}\n'
f.write_text(s, encoding='utf-8')
print('patched', name)

# أيقونة التطبيق (تُتخطى إن لم تكن موجودة)
res = pathlib.Path('android/app/src/main/res')
for d in pathlib.Path('native/res').glob('mipmap-*'):
    (res / d.name).mkdir(parents=True, exist_ok=True)
    shutil.copy(d / 'ic_launcher.png', res / d.name / 'ic_launcher.png')
for sub in ('layout', 'xml', 'drawable', 'raw'):
    src = pathlib.Path('native/res') / sub
    if src.is_dir():
        (res / sub).mkdir(parents=True, exist_ok=True)
        for f in src.iterdir():
            if f.is_file() and (sub != 'raw' or f.suffix.lower() in ('.mp3', '.ogg', '.wav')):
                shutil.copy(f, res / sub / f.name)
print('assets copied')

# كود البوصلة الأصلي
kt = pathlib.Path('android/app/src/main/kotlin/com/nurislam/nur_islam')
kt.mkdir(parents=True, exist_ok=True)
for f in pathlib.Path('native/kotlin').glob('*.kt'):
    shutil.copy(f, kt / f.name)
print('compass copied')
