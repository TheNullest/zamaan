// Android identity and signing. Normal release builds are unsigned unless a
// private signing configuration is explicitly supplied by the release operator.
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Keep evaluation installs in a separate package and on the debug certificate.
val recoveryEvaluation = providers.gradleProperty("zamaanRecoveryEvaluation").orNull == "true"

// The environment contains only the location of a private properties file.
// A configured but incomplete signer fails instead of producing an unsigned artifact.
val releaseSigningFile = if (recoveryEvaluation) null else
    providers.environmentVariable("ZAMAAN_ANDROID_SIGNING_FILE").orNull?.let { file(it) }
val releaseSigning = releaseSigningFile?.let { signingFile ->
    Properties().apply { signingFile.inputStream().use { load(it) } }
}

android {
    namespace = "com.rohaan.zamaan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // The local-notification adapter requires Java time desugaring below API 26.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.rohaan.zamaan"
        // Evaluate with a separate UID, private files and notification state.
        // Dart also requires an explicit evaluation slot and this package ID.
        if (recoveryEvaluation) {
            applicationIdSuffix = ".recoveryevaluation"
        }
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigning != null && releaseSigningFile != null) {
            create("production") {
                // Resolve relative keystore locations beside the private properties file.
                fun requiredProperty(name: String): String =
                    requireNotNull(releaseSigning.getProperty(name)?.takeIf { it.isNotBlank() }) {
                        "Missing Android release signing property: $name"
                    }

                storeFile = releaseSigningFile.parentFile.resolve(requiredProperty("storeFile"))
                storePassword = requiredProperty("storePassword")
                keyAlias = requiredProperty("keyAlias")
                keyPassword = requiredProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (recoveryEvaluation) signingConfigs.getByName("debug")
                else signingConfigs.findByName("production")
        }
    }
}

kotlin {
    // Keep Kotlin bytecode aligned with Java's target under Kotlin Gradle 2.4.
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Keep this aligned with the pinned flutter_local_notifications release.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
