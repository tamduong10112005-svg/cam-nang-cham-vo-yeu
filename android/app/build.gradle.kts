import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val uploadSigning = Properties().apply {
    val signingFile = rootProject.file("key.properties")
    if (signingFile.exists()) signingFile.inputStream().use { load(it) }
}

android {
    namespace = "vn.camnangchamvoyeu"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "vn.camnangchamvoyeu"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            val keystorePath = uploadSigning.getProperty("storeFile")
            val keystoreFile = if (keystorePath != null) rootProject.file(keystorePath) else null
            if (keystoreFile != null && keystoreFile.exists() && uploadSigning.getProperty("keyAlias") != null) {
                signingConfig = signingConfigs.create("playUpload") {
                    keyAlias = uploadSigning.getProperty("keyAlias")
                    keyPassword = uploadSigning.getProperty("keyPassword")
                    storeFile = keystoreFile
                    storePassword = uploadSigning.getProperty("storePassword")
                }
            } else {
                signingConfig = null
                tasks.matching { it.name == "preReleaseBuild" }.configureEach {
                    doFirst { throw GradleException("Release requires android/key.properties and a valid signing keystore.") }
                }
            }
        }
    }
}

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
