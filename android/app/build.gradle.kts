import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. Locally the values come from android/key.properties (see
// docs/releasing.md); in CI from BRISK_* environment variables set by the
// release workflow. Neither file nor variables are ever committed.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) FileInputStream(file).use { load(it) }
}

fun signingValue(property: String, environment: String): String? =
    keystoreProperties.getProperty(property) ?: System.getenv(environment)

val releaseStoreFile = signingValue("storeFile", "BRISK_KEYSTORE_PATH")

// The release workflow sets this so a missing key fails the build instead of
// publishing a debug-signed APK that cannot update an installed release.
if (releaseStoreFile == null && System.getenv("BRISK_REQUIRE_RELEASE_SIGNING") == "true") {
    throw GradleException("Release signing is required but no keystore is configured.")
}

android {
    namespace = "com.jbenjamin01.brisk"
    // flutter_local_notifications 23 needs API 37 to compile; runtime support
    // is still decided by minSdk.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications for scheduled notifications.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.jbenjamin01.brisk"
        // Android 8.0 — see docs/product/requirements.md (non-functional requirements).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = file(releaseStoreFile)
                storePassword = signingValue("storePassword", "BRISK_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "BRISK_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "BRISK_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Without a keystore (contributors, forks) release builds fall back
            // to the debug key so `flutter run --release` keeps working.
            signingConfig = signingConfigs.findByName("release")
                ?: signingConfigs.getByName("debug")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
