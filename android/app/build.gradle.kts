plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: sirf environment / GitHub secrets se.
// Keystore ya password repo mein kabhi nahi. Secrets na hon toh
// release build fail-closed hai — debug key se release nahi banta,
// warna purane users ke upar update nahi hoga.
val keystorePath = System.getenv("KADAK_KEYSTORE_PATH")
val keystorePassword = System.getenv("KADAK_KEYSTORE_PASSWORD")
val keyAlias = System.getenv("KADAK_KEY_ALIAS")
val keyPassword = System.getenv("KADAK_KEY_PASSWORD")
val hasReleaseSigning = !keystorePath.isNullOrBlank() &&
    !keystorePassword.isNullOrBlank() &&
    !keyAlias.isNullOrBlank() &&
    !keyPassword.isNullOrBlank()
val wantsRelease = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}
if (wantsRelease && !hasReleaseSigning) {
    throw GradleException(
        "Release signing secrets nahi mile (KADAK_KEYSTORE_PATH, " +
            "KADAK_KEYSTORE_PASSWORD, KADAK_KEY_ALIAS, KADAK_KEY_PASSWORD). " +
            "Debug key se release banana mana hai."
    )
}

android {
    namespace = "com.techkadak.kadakstore"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlin {
        compilerOptions {
            jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
        }
    }

    defaultConfig {
        // Purane users ke upar in-app update ke liye package same rakha hai.
        applicationId = "com.techkadak.kadakstore"
        minSdk = 24
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(keystorePath!!)
                storePassword = keystorePassword
                this.keyAlias = keyAlias
                this.keyPassword = keyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
