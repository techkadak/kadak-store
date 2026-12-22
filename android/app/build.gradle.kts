plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: sirf environment / GitHub secrets se.
// Keystore ya password repo mein kabhi nahi. Secrets na hon toh
// release build fail-closed hai — debug key se release nahi banta,
// warna purane users ke upar update nahi hoga.
val keystorePath = System.getenv("KADAK_KEYSTORE_PATH")?.trim()
val keystorePassword = System.getenv("KADAK_KEYSTORE_PASSWORD")?.trim()
val keyAlias = System.getenv("KADAK_KEY_ALIAS")?.trim()
// PKCS12 keystore mein key password store password jaisa hi hota hai,
// isliye KADAK_KEY_PASSWORD khali ho toh keystorePassword fallback hai.
val keyPassword = System.getenv("KADAK_KEY_PASSWORD")
    ?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: keystorePassword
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
            "KADAK_KEYSTORE_PASSWORD, KADAK_KEY_ALIAS; KADAK_KEY_PASSWORD " +
            "khali ho toh keystore password fallback hai). " +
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
