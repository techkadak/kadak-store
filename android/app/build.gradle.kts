plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: sirf environment / GitHub secrets se.
// Keystore ya password repo mein kabhi nahi. Secrets na hon toh
// release build fail-closed hai — debug key se release nahi banta,
// warna purane users ke upar update nahi hoga.
val signingStorePath = System.getenv("KADAK_KEYSTORE_PATH")?.trim()
val signingStorePassword = System.getenv("KADAK_KEYSTORE_PASSWORD")?.trim()
val signingKeyAlias = System.getenv("KADAK_KEY_ALIAS")?.trim()
// PKCS12 keystore mein key password store password jaisa hi hota hai,
// isliye KADAK_KEY_PASSWORD khali ho toh signingStorePassword fallback hai.
val signingKeyPassword = System.getenv("KADAK_KEY_PASSWORD")
    ?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: signingStorePassword
val hasReleaseSigning = !signingStorePath.isNullOrBlank() &&
    !signingStorePassword.isNullOrBlank() &&
    !signingKeyAlias.isNullOrBlank() &&
    !signingKeyPassword.isNullOrBlank()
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
                storeType = "PKCS12"
                storeFile = file(signingStorePath!!)
                storePassword = signingStorePassword
                keyAlias = signingKeyAlias
                keyPassword = signingKeyPassword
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
