import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 스토어용 서명 키 정보. key.properties 는 git 에 올리지 않습니다(docs/store-deploy.md).
// 파일이 없으면 디버그 키로 서명해 flutter run --release 는 그대로 됩니다.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// 스토어에 올리는 묶음(appbundle)은 디버그 키로 서명되면 안 됩니다.
// 디버그 키는 누구나 만들 수 있어 서명이 앱의 주인을 증명하지 못하고, 나중에 진짜 키로 바꿔 올릴 수도 없습니다.
// 그래서 키 파일 없이 bundleRelease 를 하면 여기서 멈추고, 연습용 release APK 는 그대로 디버그 키로 만듭니다.
val buildingStoreBundle = gradle.startParameter.taskNames.any { it.contains("bundleRelease", ignoreCase = true) }
if (buildingStoreBundle && !keystorePropertiesFile.exists()) {
    throw GradleException("android/key.properties 가 없어 스토어용 묶음을 만들 수 없습니다. docs/store-deploy.md 를 보고 서명 키를 먼저 만드세요.")
}

android {
    namespace = "com.goldmagnet.jeju_hanbakwi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.goldmagnet.jeju_hanbakwi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
