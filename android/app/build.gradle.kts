import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// CI passes the same keys as environment variables instead of a .env file.
val signingEnv = Properties().apply {
    val file = rootProject.file("../.env")
    if (file.exists()) file.inputStream().use { load(it) }
}
fun signingValue(key: String): String? = System.getenv(key) ?: signingEnv.getProperty(key)

val keystorePath = signingValue("SHELLY_KEYSTORE_PATH")
val releaseRequested = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (releaseRequested && keystorePath == null) {
    throw GradleException("Release build needs SHELLY_KEYSTORE_PATH in .env or the environment")
}

android {
    namespace = "io.github.juanjrp.shelly"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.juanjrp.shelly"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePath != null) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = signingValue("SHELLY_KEYSTORE_PASSWORD")
                keyAlias = signingValue("SHELLY_KEY_ALIAS")
                keyPassword = signingValue("SHELLY_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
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
