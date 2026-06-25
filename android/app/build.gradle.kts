plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    // NOTE: The Google Services plugin (com.google.gms.google-services) is intentionally
    // disabled until Firebase is set up. To enable push notifications later:
    //   1. Create a Firebase project at https://console.firebase.google.com
    //   2. Add an Android app (package: com.society.gatepass.gatepass_app)
    //   3. Download google-services.json into android/app/
    //   4. Uncomment the next line AND add it to settings.gradle.kts plugins{} with a version
    //   5. Run `firebase init` (or add the FlutterFire config manually)
    // id("com.google.gms.google-services")
}

android {
    namespace = "com.society.gatepass.gatepass_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.society.gatepass.gatepass_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}