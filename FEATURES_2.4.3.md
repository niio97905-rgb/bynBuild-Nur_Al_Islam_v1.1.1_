# Noor Islam 2.4.3 — Features 4, 5, 6

## 4. Madinah Mushaf pages and memorization mode
- Added a 604-page Madinah Mushaf reader with horizontal page navigation and zoom.
- Page images are loaded one at a time and cached in the app documents directory for later offline use.
- Added memorization mode: page verses are shown as concealed lines and each verse can be revealed or hidden independently for review.
- Verse data is cached through the app's existing network cache. The initial uncached page requires an internet connection.
- Page images are sourced from the Quran-Images repository; see `THIRD_PARTY_NOTICES.md`.

## 5. Background recitation and sleep timer
- Integrated `just_audio_background` and media metadata for each ayah.
- Android media notification provides playback controls while the app is in the background or the screen is locked.
- Added a sleep timer with 5, 10, 15, 30, 45, and 60 minute presets and cancellation.

## 6. Offline hadith search
- Builds a normalized search index when a hadith collection is first loaded.
- Search uses the local index and remains available offline after the collection has been cached once.
- Added a 280 ms debounce to avoid filtering the full collection on every keystroke.

## Build note
The environment used to prepare this archive did not have Flutter/Dart installed, so `flutter pub get`, `flutter analyze`, and an APK build could not be run locally. The existing GitHub Actions workflow remains the build path.
