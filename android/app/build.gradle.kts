plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The former iPhone trial flag remains an alias for existing build scripts.
val mirrorLineTrial = providers.gradleProperty("mirrorLineTrial").orNull == "true" ||
    providers.gradleProperty("iphoneTrial").orNull == "true"

android {
    namespace = "io.github.yildizib.mirrorline"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Keep the package ID of existing Plus installations.
        applicationId = "io.github.yildizib.mirrorline.qrtest"
        manifestPlaceholders["trialLabel"] = "MirrorLine+"
        manifestPlaceholders["listenerLabel"] = "MirrorLine+ Notification Listener"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 28 // APK Signature Scheme v3 supports signing key rotation on API 28+.
        targetSdk = 37
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (mirrorLineTrial) {
        defaultConfig.applicationId = "io.github.fatihbiyiklio.mirrorlineplus"
        buildTypes.getByName("debug").versionNameSuffix = "-test"
    }

    buildTypes {
        release {
            // The release APK is signed separately with apksigner and its signing lineage.
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (mirrorLineTrial) versionNameSuffix = "-test"
            signingConfig = if (mirrorLineTrial) signingConfigs.getByName("debug") else null
        }
    }
}

dependencies {
    implementation(fileTree("libs") { include("shizuku-*.jar") })
    implementation(files("libs/bcprov-jdk18on-1.84.jar"))
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
