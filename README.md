# DayBy

Личный планировщик на Flutter для Web и Android. В DayBy есть списки задач, календарь, ежедневные привычки, статистика и настройки. Интерфейс доступен на русском, кыргызском и английском. Тёмная тема включена при первом открытии.

## Запуск в Chrome

```powershell
flutter pub get
flutter run -d web-server --web-port=8080
```

Открой http://localhost:8080 в Chrome. Для хранения между запусками используй тот же браузер и адрес. DayBy 2.0 подхватывает списки и отметки из первой версии, сохраняя исходную запись. На Android данные хранятся в приложении.

Календарь показывает задачи со сроком на выбранный день. Статистика продуктивности учитывает задачи со сроком в выбранном периоде. Количество завершений и график используют день отметки. В Web напоминания работают, пока DayBy открыт. Android планирует уведомление на устройстве.

## Проверка

```powershell
flutter pub get
dart format .
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

- [Android SDK и сборка APK](docs/android.md)
- [Firebase и провайдеры входа](docs/firebase.md)
- [Подготовка WhatsApp Business](docs/whatsapp.md)
