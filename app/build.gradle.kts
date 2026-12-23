
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import com.google.gms.googleservices.GoogleServicesPlugin.MissingGoogleServicesStrategy

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.system.irtqaa"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.system.irtqaa"
        minSdk = 26
        targetSdk = 35

        // The acceptance device is HONOR 50 (arm64); keep the single test APK lean.
        ndk {
            abiFilters += "arm64-v8a"
        }

        versionCode = 2
        versionName = "1.1-preview"
    }

    // Godot AARs can be added after exporting the canonical project.
    aaptOptions {
        ignoreAssetsPattern = "!.svn:!.git:!.gitignore:!.ds_store:!*.scc:<dir>_*:!CVS:!thumbs.db:!picasa.ini:!*~"
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    signingConfigs {
        create("systemCiDebug") {
            val keystorePath = System.getenv("SYSTEM_ANDROID_DEBUG_KEYSTORE")
            if (!keystorePath.isNullOrBlank()) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("SYSTEM_ANDROID_DEBUG_STORE_PASSWORD")
                keyAlias = System.getenv("SYSTEM_ANDROID_DEBUG_KEY_ALIAS")
                keyPassword = System.getenv("SYSTEM_ANDROID_DEBUG_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        debug {
            // Install the verification build beside the existing SYSTEM app.
            applicationIdSuffix = ".preview"
            versionNameSuffix = "-side-by-side"
            buildConfigField("boolean", "IS_PREVIEW_BUILD", "true")
            // Use the same owner-controlled CI key for every preview build when configured.
            if (!System.getenv("SYSTEM_ANDROID_DEBUG_KEYSTORE").isNullOrBlank()) {
                signingConfig = signingConfigs.getByName("systemCiDebug")
            }
        }
        release {
            buildConfigField("boolean", "IS_PREVIEW_BUILD", "false")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

googleServices {
    // The isolated preview package is intentionally guest-only and has no
    // separate Firebase Android app registration yet.
    missingGoogleServicesStrategy = MissingGoogleServicesStrategy.WARN
}

// The side-by-side debug preview uses the guest-only account path. It has a
// distinct application ID and intentionally has no Firebase Android client.
// Keep Firebase enabled for the normal release variant.
tasks.configureEach {
    if (name == "processDebugGoogleServices") {
        enabled = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    // Godot runtime is supplied by the pinned Maven Central AAR.
    // Optional local Android libraries can still be placed in this folder.
    implementation(fileTree(mapOf("dir" to "libs/godot-runtime", "include" to listOf("*.jar", "*.aar"))))
    implementation("org.godotengine:godot:4.3.0.stable")
    implementation("androidx.fragment:fragment:1.7.1")
    implementation(platform("androidx.compose:compose-bom:2024.12.01"))

    implementation("androidx.activity:activity-compose:1.10.0")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.ui:ui-tooling-preview")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.navigation:navigation-compose:2.8.5")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")

    // SYSTEM Cinematic Video Player
    implementation("androidx.media3:media3-exoplayer:1.5.1")
    implementation("androidx.media3:media3-ui:1.5.1")

    implementation(platform("com.google.firebase:firebase-bom:35.1.0"))

    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore")
    implementation("com.google.firebase:firebase-storage")
    implementation("com.google.firebase:firebase-functions")
}
