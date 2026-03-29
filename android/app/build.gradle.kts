plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.room"

    // Option 1: garde les valeurs Flutter pour compileSdk, mais fixe l'NDK
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"      // <-- FORCÉ pour résoudre le mismatch NDK

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.example.room"

        // minSdk: FORCÉ à 23 (firebase_auth l'exige)
        // (ne pas laisser flutter.minSdkVersion si c'est 21)
        minSdk = 23                    // <-- FORCÉ pour résoudre l'erreur uses-sdk

        // tu peux garder la cible Flutter :
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // (facultatif, mais propre si tu veux figer compile/target)
    // compileSdk = 34
    // defaultConfig { targetSdk = 34 }
}

flutter {
    source = "../.."
}
