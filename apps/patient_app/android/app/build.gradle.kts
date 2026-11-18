import java.io.FileInputStream
import java.util.Properties
import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()

// Optional public Firebase resources for Android's background-process startup.
// No private service account key belongs in the app or repository. Both this
// flag and a local config path must be explicitly supplied for a push build.
val nativePushEnabled = System.getenv("YAKRI_ENABLE_STAFF_PUSH_NATIVE") == "true"
val nativePushConfig: Map<*, *>? = if (nativePushEnabled) {
    val path = System.getenv("YAKRI_FIREBASE_ANDROID_CONFIG")
    require(!path.isNullOrBlank()) { "Android push build requires a local Firebase public config path." }
    val configFile = file(path)
    require(configFile.isFile) { "Android push public config file was not found." }
    val value = JsonSlurper().parse(configFile)
    require(value is Map<*, *>) { "Invalid Firebase public config." }
    value
} else null

fun fcmConfig(name: String, pattern: Regex): String {
    val value = nativePushConfig?.get(name) as? String
    require(value != null && pattern.matches(value)) { "Invalid or missing Firebase public configuration." }
    return value
}
if (hasReleaseSigning) {
    FileInputStream(keystorePropertiesFile).use(keystoreProperties::load)
}

android {
    buildFeatures {
        resValues = nativePushEnabled
    }
    namespace = "kr.ac.daelim.yakri.yakri_patient"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "kr.ac.daelim.yakri.yakri_patient"
        if (nativePushConfig != null) {
            val sender = fcmConfig("YAKRI_FCM_SENDER_ID", Regex("[0-9]{6,20}"))
            val appId = fcmConfig("YAKRI_FCM_APP_ID", Regex("1:[0-9]{6,20}:android:[a-fA-F0-9]+"))
            require(appId.startsWith("1:$sender:android:")) { "Firebase app and sender do not match." }
            resValue("string", "google_app_id", appId)
            resValue("string", "gcm_defaultSenderId", sender)
            resValue("string", "project_id", fcmConfig("YAKRI_FCM_PROJECT_ID", Regex("[a-z][a-z0-9-]{4,28}[a-z0-9]")))
            resValue("string", "google_api_key", fcmConfig("YAKRI_FCM_API_KEY", Regex("[A-Za-z0-9_-]{20,160}")))
        }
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
    }


    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to the debug key for a distributable build.
            signingConfig = if (hasReleaseSigning) signingConfigs.getByName("release") else null
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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

dependencies {
    implementation("com.google.mlkit:text-recognition-korean:16.0.1")
}
