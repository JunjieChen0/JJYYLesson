import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

val envKeystorePath = System.getenv("JJYY_KEYSTORE_PATH")
val releaseStoreFilePath = keystoreProperties.getProperty("storeFile") ?: envKeystorePath
val releaseStorePassword =
    keystoreProperties.getProperty("storePassword") ?: System.getenv("JJYY_KEYSTORE_PASSWORD")
val releaseKeyAlias = keystoreProperties.getProperty("keyAlias") ?: System.getenv("JJYY_KEY_ALIAS")
val releaseKeyPassword =
    keystoreProperties.getProperty("keyPassword") ?: System.getenv("JJYY_KEY_PASSWORD")

val releaseStoreFile = if (!releaseStoreFilePath.isNullOrBlank()) {
    val direct = file(releaseStoreFilePath)
    if (direct.exists()) direct else rootProject.file(releaseStoreFilePath)
} else {
    null
}

val hasReleaseSigning = releaseStoreFile != null &&
    releaseStoreFile.exists() &&
    !releaseStorePassword.isNullOrBlank() &&
    !releaseKeyAlias.isNullOrBlank() &&
    !releaseKeyPassword.isNullOrBlank()

val allowDebugReleaseSigning =
    (project.findProperty("allowDebugReleaseSigning")?.toString()?.toBooleanStrictOrNull() == true) ||
        (System.getenv("JJYY_ALLOW_DEBUG_RELEASE_SIGNING") == "true")

android {
    namespace = "com.njustschedule.njust_schedule"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.junjie.jjyylesson"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Drops the texts of the libraries in languages the app does not have.
    androidResources {
        localeFilters += listOf("zh", "zh-rCN", "en")
    }

    // Compressed libraries halve the download. They are unpacked on install, so
    // the installed app takes more room.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            } else if (allowDebugReleaseSigning) {
                signingConfig = signingConfigs.getByName("debug")
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

gradle.taskGraph.whenReady {
    val needsRelease = allTasks.any {
        val name = it.name.lowercase()
        name.contains("release") &&
            (name.contains("assemble") ||
                name.contains("bundle") ||
                name.contains("package") ||
                name.contains("validatesigning"))
    }
    if (needsRelease && !hasReleaseSigning && !allowDebugReleaseSigning) {
        throw org.gradle.api.GradleException(
            "Release signing keystore is required for release builds " +
                "(configure android/key.properties or JJYY_KEYSTORE_* env vars).",
        )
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
    implementation("androidx.work:work-runtime-ktx:2.10.0")
    implementation("com.google.zxing:core:3.5.3")
    implementation("androidx.camera:camera-core:1.4.1")
    implementation("androidx.camera:camera-camera2:1.4.1")
    implementation("androidx.camera:camera-lifecycle:1.4.1")
    implementation("androidx.camera:camera-view:1.4.1")
    implementation("androidx.activity:activity-ktx:1.9.3")
}
