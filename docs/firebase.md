# Firebase Authentication

В стандартной сборке доступна регистрация и вход через mastodon.social. Firebase добавляет вход по электронной почте и другие настроенные провайдеры. Списки, задачи, привычки и настройки хранятся на устройстве. Выход из аккаунта оставляет эти данные на месте.

## Настройка проекта

1. В [Firebase Console](https://console.firebase.google.com/) зарегистрируй Web App и Android App с идентификатором `com.dayby.dayby`. Достаточно проекта на Spark для входа по почте и OAuth-провайдеров в пределах его условий.
2. Скопируй `.dayby-firebase.example.json` в `.dayby-firebase.json`. Перенеси из настроек приложений `projectId`, `messagingSenderId`, `authDomain`, `appId` и `apiKey` в соответствующие поля Web и Android. Android API key и app ID можно взять из `google-services.json`. DayBy передаёт клиентские параметры через `FirebaseOptions`.
3. В Authentication включи Email/Password. Для Web добавь используемые домены в Authorized Domains, включая `localhost` для разработки. Настрой шаблон письма восстановления пароля.
4. Для Android получи SHA-1 и SHA-256 своего отладочного или релизного сертификата и добавь их к Android App в Firebase. Отладочные отпечатки можно получить через `android\gradlew.bat -p android :app:signingReport`, когда Android SDK и Java готовы. Сертификаты релизной сборки добавляются отдельно.

```powershell
flutter run -d chrome --dart-define-from-file=.dayby-firebase.json
flutter build apk --debug --dart-define-from-file=.dayby-firebase.json
```

Клиентские параметры Firebase попадут в сборку. Facebook App Secret, ключи Admin SDK и токены WhatsApp должны находиться в консолях или на сервере. `.dayby-firebase.json` и `android/facebook.properties` исключены из Git.

## Провайдеры

- **Google.** Включи провайдера в Firebase и установи `DAYBY_ENABLE_GOOGLE` в `true`. На Android добавь OAuth client для Android с тем же package name и подписью, а в `DAYBY_GOOGLE_WEB_CLIENT_ID` передай OAuth client ID типа Web из того же проекта. Web использует popup Firebase.
- **Facebook.** Создай Meta App с Facebook Login. Введи App ID и App Secret в Firebase Console, перенеси OAuth redirect URI оттуда в список разрешённых URI приложения Meta. Для Android добавь платформу, package name, класс `com.dayby.dayby.MainActivity` и key hash подписи в Meta. Создай `android/facebook.properties` с полями `appId=...` и `clientToken=...` из настроек Meta Android SDK. Установи `DAYBY_ENABLE_FACEBOOK` в `true`. Пока приложение Meta в режиме разработки, входом могут пользоваться аккаунты с доступом к этому приложению.
- **Телефон.** Android использует `verifyPhoneNumber`, Web — `signInWithPhoneNumber` и reCAPTCHA. Для локальной проверки используй Auth Emulator или настрой тестовые номера в Firebase. `DAYBY_ENABLE_PHONE` по умолчанию выключен. Реальные SMS требуют отдельного решения о биллинге и настройки разрешённых регионов.

[Email и пароль](https://firebase.google.com/docs/auth/flutter/password-auth) · [Google и Facebook](https://firebase.google.com/docs/auth/flutter/federated-auth) · [Вход по телефону](https://firebase.google.com/docs/auth/flutter/phone-auth) · [Условия отправки SMS](https://firebase.google.com/docs/auth/faq-and-troubleshooting)

## Проверка через Auth Emulator

В debug-сборке можно передать `DAYBY_AUTH_EMULATOR_HOST` и при необходимости `DAYBY_AUTH_EMULATOR_PORT` вместе с клиентскими параметрами. Для Web хост — `127.0.0.1`, для стандартного Android Emulator — `10.0.2.2`. Auth Emulator выводит тестовые SMS-коды в своём терминале. [Настройка Auth Emulator](https://firebase.google.com/docs/emulator-suite/connect_auth)
