import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties()
if (signingPropertiesFile.isFile) {
    signingPropertiesFile.inputStream().use(signingProperties::load)
}

val releaseStoreFilePath = signingProperties.getProperty("storeFile")
val releaseKeystoreFile = releaseStoreFilePath
    ?.takeIf(String::isNotBlank)
    ?.let(rootProject::file)
val releaseSigningConfigured =
    listOf("storePassword", "keyPassword", "keyAlias", "storeFile")
        .all { !signingProperties.getProperty(it).isNullOrBlank() } &&
        releaseKeystoreFile?.isFile == true

val validateAndroidUploadKey = tasks.register("validateAndroidUploadKey") {
    doLast {
        if (!releaseSigningConfigured) {
            throw GradleException(
                "Release builds require a valid android/key.properties file and an existing keystore. See android/key.properties.example."
            )
        }
    }
}

tasks.configureEach {
    if (name.contains("Release", ignoreCase = true)) {
        dependsOn(validateAndroidUploadKey)
    }
}

android {
    namespace = "com.aquera"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Keep this aligned with the Firebase Android app in google-services.json.
        // The Kotlin namespace stays com.aquera; the installed id is com.example.aquera.
        applicationId = "com.example.aquera"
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
        create("release") {
            if (releaseSigningConfigured) {
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
                storeFile = requireNotNull(releaseKeystoreFile)
                storePassword = signingProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
