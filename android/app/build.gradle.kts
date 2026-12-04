import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Present in CI when the base64 keystore secret is configured; absent for
// ordinary local builds, which fall back to the debug key below.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.dw.otda"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.dw.otda"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(
                    keystoreProperties.getProperty("storeFile") ?: "release.keystore",
                )
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            val tagRelease = System.getenv("GITHUB_ACTIONS") == "true" &&
                (System.getenv("GITHUB_REF_TYPE") == "tag" || System.getenv("GITHUB_EVENT_NAME") == "workflow_dispatch")
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                if (tagRelease) {
                    throw GradleException(
                        "Refusing to publish an unsigned release: ANDROID_KEYSTORE_BASE64/key.properties is missing.",
                    )
                }
                // Local release builds may use the debug key; a tag/manual release
                // in CI must never silently ship a different signer.
                signingConfigs.getByName("debug")
            }
        }
    }

}

// The widget is plain RemoteViews now (no Glance). The Compose plugin stays applied only because the
// build is known to work with it: removing it also changes how Kotlin is applied to this module.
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
