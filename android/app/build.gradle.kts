import java.io.File
import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.isFile) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun resolveSigningProp(propKey: String, envKey: String): String? {
    val fromFile = keystoreProperties.getProperty(propKey)?.trim()
    if (!fromFile.isNullOrEmpty()) return fromFile
    val fromEnv = System.getenv(envKey)?.trim()
    if (!fromEnv.isNullOrEmpty()) return fromEnv
    return null
}

val releaseStoreFilePath = resolveSigningProp("storeFile", "MATERIALSIP_KEYSTORE_PATH")
val releaseStorePassword = resolveSigningProp("storePassword", "MATERIALSIP_KEYSTORE_PASSWORD")
val releaseKeyAlias = resolveSigningProp("keyAlias", "MATERIALSIP_KEY_ALIAS")
val releaseKeyPassword = resolveSigningProp("keyPassword", "MATERIALSIP_KEY_PASSWORD")

val releaseStoreFile = releaseStoreFilePath?.let { path ->
    val raw = File(path)
    if (raw.isAbsolute) raw else rootProject.file(path)
}

val hasReleaseSigning =
    releaseStoreFile != null &&
        releaseStoreFile.isFile &&
        !releaseStorePassword.isNullOrEmpty() &&
        !releaseKeyAlias.isNullOrEmpty() &&
        !releaseKeyPassword.isNullOrEmpty()

val allowDebugSigning = (project.findProperty("allowDebugSigning") as String?)?.toBoolean() == true

android {
    namespace = "io.github.cybertveu.materialsip"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.cybertveu.materialsip"
        // Minimum Android 7.0 (API 24) for modern VoIP audio, TLS, and Flutter/PJSIP ABI support.
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // When building with `--split-per-abi`, Flutter automatically configures
        // ABI splits (armeabi-v7a, arm64-v8a, x86_64) and adds 1000 * ABI_VERSION.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    androidResources {
        localeFilters += listOf("en", "ru", "lv")
    }

    // Optional native PJSIP Android libraries built per ABI (arm64-v8a, armeabi-v7a, x86_64).
    sourceSets {
        getByName("main") {
            jniLibs.srcDirs("../../native/prebuilt/android")
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        jniLibs {
            // Deflate-compress native libraries (.so) inside APK to drastically reduce download size.
            useLegacyPackaging = true
        }
    }
}

gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any {
        it.name.contains("Release", ignoreCase = false) &&
            (it.name.startsWith("assemble") || it.name.startsWith("bundle") || it.name.startsWith("package"))
    }
    if (buildingRelease && !hasReleaseSigning && !allowDebugSigning) {
        throw GradleException(
            "Release signing is not configured. Create android/key.properties (see android/key.properties.example) " +
                "or set MATERIALSIP_KEYSTORE_* env vars, or pass -PallowDebugSigning=true for an unsigned/debug test build."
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
