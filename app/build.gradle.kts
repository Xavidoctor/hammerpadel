plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.hammertechsports.reloj"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.hammertechsports.reloj"
        minSdk = 30 // Wear OS 3 o superior (Galaxy Watch 4, 5, 6...)
        targetSdk = 34
        versionCode = 1
        versionName = "0.1.0-prototipo"
    }

    buildTypes {
        debug {
            buildConfigField("boolean", "VISTA_MOVIL", "false")
        }
        release {
            isMinifyEnabled = false
            buildConfigField("boolean", "VISTA_MOVIL", "false")
        }
        // Para ver la app del reloj en un móvil, dentro de un círculo del tamaño del reloj.
        create("vista") {
            initWith(getByName("debug"))
            applicationIdSuffix = ".vista"
            versionNameSuffix = "-vista-movil"
            buildConfigField("boolean", "VISTA_MOVIL", "true")
            matchingFallbacks += listOf("debug")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.12.01")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.wear.compose:compose-material:1.4.0")
    implementation("androidx.wear.compose:compose-foundation:1.4.0")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("com.google.android.gms:play-services-wearable:18.2.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.9.0")
}
