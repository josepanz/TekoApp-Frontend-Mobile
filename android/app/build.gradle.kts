import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services") apply false
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// `google-services.json` no se commitea (gitignored, ver .env/secrets locales) — sin el archivo,
// el plugin de Google Services rompe el build (`processReleaseGoogleServices`), lo que tumbaba el
// build de release en CI. Se aplica solo si el archivo existe: local (con el archivo real de
// José) tiene push funcional; CI compila igual, sin Firebase.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// Versiones transitivas de lo que se compila y empaqueta en release, fijadas en gradle.lockfile (ver
// README, "Dependencias Android"). El engine de Flutter se ignora: su version la fija el SDK.
dependencyLocking {
    ignoredDependencies.add("io.flutter:*")
}

configurations.matching {
    it.name == "releaseCompileClasspath" || it.name == "releaseRuntimeClasspath"
}.configureEach {
    resolutionStrategy.activateDependencyLocking()
}

dependencies {
  // Import the Firebase BoM
  implementation(platform("com.google.firebase:firebase-bom:34.18.0"))

  // TODO: Add the dependencies for Firebase products you want to use
  // When using the BoM, don't specify versions in Firebase dependencies
  // https://firebase.google.com/docs/android/setup#available-libraries
}

// key.properties no se commitea (ver .gitignore) - lo genera release.yml a partir de los
// secrets ANDROID_KEYSTORE_BASE64/ANDROID_KEYSTORE_PASSWORD/ANDROID_KEY_ALIAS/ANDROID_KEY_PASSWORD
// (ver ARCHITECTURE.md, seccion CI/CD). Sin ese archivo un build de release falla, salvo que se
// pida firmar con la key de debug para una prueba local (ver checkReleaseSigning mas abajo).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "py.com.tekoapp.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "py.com.tekoapp.mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // La key de debug solo llega a usarse si checkReleaseSigning dejo pasar el build.
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Flag explicito para builds de release locales sin keystore:
// `flutter build apk --release -P allowDebugSigning=true` (o -PallowDebugSigning=true en gradlew).
val allowDebugSigning = providers.gradleProperty("allowDebugSigning").orNull == "true"

val checkReleaseSigning = tasks.register("checkReleaseSigning") {
    val canSign = hasReleaseSigning || allowDebugSigning
    doLast {
        if (!canSign) {
            throw GradleException(
                "Build de release sin keystore: falta android/key.properties. " +
                    "Para una prueba local firmada con la key de debug, agregar " +
                    "-P allowDebugSigning=true al comando de flutter.",
            )
        }
    }
}

// preReleaseBuild es la primera tarea de la variante release (APK y AAB); debug y profile no
// pasan por aca.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(checkReleaseSigning)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
