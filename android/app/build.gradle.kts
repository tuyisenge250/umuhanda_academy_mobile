import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. The upload key stays on the computer that builds the release:
// android/key.properties and the .jks file are never committed (see docs/06-release.md).
val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.exists()) {
    keyPropertiesFile.inputStream().use { keyProperties.load(it) }
}
val hasReleaseKey = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !keyProperties.getProperty(it).isNullOrBlank() }

android {
    namespace = "com.umuhandawacu.umuhanda_academy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.umuhandawacu.umuhanda_academy"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // The debug key is only a stand-in for a throwaway test build (see the check below).
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }
}

// A release must never be signed with the debug key by accident: the store refuses it, and an app
// signed that way cannot be updated from another computer. Without android/key.properties a release
// build stops, unless it is only a test build that will not be published (ALLOW_DEBUG_SIGNED_RELEASE=1).
if (!hasReleaseKey && System.getenv("ALLOW_DEBUG_SIGNED_RELEASE") != "1") {
    tasks.matching { it.name == "preReleaseBuild" }.configureEach {
        doFirst {
            throw GradleException(
                "Release builds need the upload key: create android/key.properties (see docs/06-release.md). " +
                    "For a test build that will NOT be published, run the same command with ALLOW_DEBUG_SIGNED_RELEASE=1."
            )
        }
    }
}

flutter {
    source = "../.."
}
