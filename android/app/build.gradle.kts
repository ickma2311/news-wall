plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.compose.compiler)
}

// Copy the shared card data (../../data/cards.json) into the APK, so web and app show the same cards.
val copyCards by tasks.registering(Copy::class) {
    from(rootProject.file("../data/cards.json"))
    into(layout.buildDirectory.dir("generated/newswall-assets"))
}

android {
    namespace = "com.ickma.newswall"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.ickma.newswall"
        minSdk = 35
        targetSdk = 35
        versionCode = 1
        versionName = "0.1.0"
        ndk { abiFilters.add("arm64-v8a") }
        // AI follow-up service. 10.0.2.2 is the host computer as seen from an Android emulator.
        // Override at build time: ./gradlew assembleDebug -PaskUrl=https://example.com/api/ask
        val askUrl = (project.findProperty("askUrl") as String?) ?: "http://10.0.2.2:8000/api/ask"
        buildConfigField("String", "ASK_URL", "\"$askUrl\"")
    }

    sourceSets["main"].assets.srcDir(layout.buildDirectory.dir("generated/newswall-assets"))

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
    kotlinOptions { jvmTarget = "11" }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

tasks.named("preBuild") { dependsOn(copyCards) }

dependencies {
    implementation(platform(libs.spatial.bom))
    implementation(libs.spatial.core)
    implementation(libs.spatial.ui.platform)
    implementation(libs.spatial.ui.foundation)
    implementation(libs.spatial.ui.design)

    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.annotation)
    implementation(libs.androidx.appcompat)
    implementation(libs.kotlinx.coroutines.android)

    testImplementation(libs.junit)
}

// The Spatial SDK ships its own Compose UI and foundation. Keep the stock ones out (as in the PICO samples).
configurations.all {
    resolutionStrategy {
        exclude("androidx.compose.ui", "ui")
        exclude("androidx.compose.ui", "ui-graphics")
        exclude("androidx.compose.ui", "ui-text")
        exclude("androidx.compose.foundation", "foundation")
    }
}
