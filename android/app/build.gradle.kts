import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val facebookConfig = Properties().apply {
    val config = rootProject.file("facebook.properties")
    if (config.isFile) config.inputStream().use { load(it) }
}
val facebookAppId = facebookConfig.getProperty("appId", "").trim()
val facebookClientToken = facebookConfig.getProperty("clientToken", "").trim()
val facebookConfigured = facebookAppId.matches(Regex("[0-9]+")) && facebookClientToken.isNotBlank()

android {
    namespace = "com.dayby.dayby"
    // flutter_local_notifications 23 requires the Android 37 SDK.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.dayby.dayby"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["daybyFacebookAutoInit"] = facebookConfigured.toString()
        resValue("string", "facebook_app_id", if (facebookConfigured) facebookAppId else "0")
        resValue("string", "facebook_client_token", if (facebookConfigured) facebookClientToken else "not-configured")
        resValue("string", "fb_login_protocol_scheme", if (facebookConfigured) "fb$facebookAppId" else "dayby-facebook-disabled")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
