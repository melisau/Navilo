import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is read from android/key.properties, which is not committed.
// See docs/ANDROID_RELEASE.md.
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) keyPropertiesFile.inputStream().use { load(it) }
}
val signingKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingSigningKeys = signingKeys.filter { keyProperties.getProperty(it).isNullOrBlank() }

android {
    namespace = "com.melisau.navilo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.melisau.navilo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (missingSigningKeys.isEmpty()) {
            create("release") {
                // A relative storeFile is resolved against the android/ folder.
                storeFile = rootProject.file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Never falls back to the debug key: checkReleaseSigning stops the build.
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Runs before every release build. Debug and profile builds do not need the key.
val checkReleaseSigning = tasks.register("checkReleaseSigning") {
    doLast {
        if (!keyPropertiesFile.exists()) {
            throw GradleException(
                "Release signing is not configured: android/key.properties is missing. " +
                    "See docs/ANDROID_RELEASE.md.",
            )
        }
        if (missingSigningKeys.isNotEmpty()) {
            throw GradleException(
                "android/key.properties is missing: ${missingSigningKeys.joinToString()}. " +
                    "See docs/ANDROID_RELEASE.md.",
            )
        }
        val store = rootProject.file(keyProperties.getProperty("storeFile"))
        if (!store.isFile) {
            throw GradleException("Release keystore not found: $store (storeFile in android/key.properties).")
        }
    }
}

tasks.configureEach {
    if (name == "preReleaseBuild") dependsOn(checkReleaseSigning)
}

flutter {
    source = "../.."
}
