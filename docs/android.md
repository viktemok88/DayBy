# Android на Windows 11

## Установка SDK

Если Android Studio отсутствует, установи её с [сайта Google](https://developer.android.com/studio) или через Windows Package Manager. При запросе прочитай и подтверди условия в установщике.

```powershell
winget install --id Google.AndroidStudio --exact --source winget
```

В Android Studio открой **More Actions → SDK Manager**. На вкладке **SDK Platforms** установи Android API 37 для компиляции DayBy и API 34, 35 и 36 для зависимостей. В **SDK Tools** установи Android SDK Build-Tools 36.0.0, Platform-Tools, Command-line Tools (latest), Android Emulator, CMake и NDK Side by side. Для DayBy нужна версия NDK `28.2.13676358`.

В **More Actions → Virtual Device Manager** создай устройство и выбери образ с Google Play для проверки входа на эмуляторе. Если SDK лежит в стандартной папке, Flutter найдёт его автоматически. При пути SDK вне стандартной папки передай этот путь команде `flutter config --android-sdk`.

```powershell
flutter doctor --android-licenses
flutter doctor
flutter emulators
flutter devices
flutter build apk --debug
```

Прочитай лицензии и подтверди те, которые принимаешь. Отладочный APK появится в `build/app/outputs/flutter-apk/app-debug.apk`. Для Android достаточно инструментов выше. [Настройка Android для Flutter](https://docs.flutter.dev/platform-integration/android/setup)
