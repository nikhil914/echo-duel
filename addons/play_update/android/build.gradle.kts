import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// AGP, Kotlin, SDK and fragment versions follow Godot 4.6.3's Android build template.
plugins {
    id("com.android.library") version "8.6.1"
    id("org.jetbrains.kotlin.android") version "2.1.21"
}

android {
    namespace = "com.redbrickdev.echoduel.update"
    compileSdk = 36

    defaultConfig {
        minSdk = 24
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

dependencies {
    compileOnly("org.godotengine:godot:4.6.3.stable")
    // Keep in step with export_plugin.gd, which adds it to the game.
    implementation("com.google.android.play:app-update:2.1.0")
    implementation("androidx.fragment:fragment:1.8.6")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.18.1")
}

// The export plugin picks the library up from bin/.
val copyAar by tasks.registering(Copy::class) {
    from(layout.buildDirectory.file("outputs/aar/play_update-release.aar"))
    into(layout.projectDirectory.dir("../bin"))
    rename { "play_update.aar" }
}

afterEvaluate {
    tasks.named("assembleRelease") { finalizedBy(copyAar) }
}
