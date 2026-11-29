import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A configuração do Firebase vem do `.env` (flutter ... --dart-define-from-file=.env).
// O Flutter repassa os valores ao Gradle em `-Pdart-defines` (base64, separados por
// vírgula) e aqui eles viram os mesmos recursos que o plugin google-services gerava
// a partir do google-services.json.
val envDoApp: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotEmpty() }
        ?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        ?.associate { it.substringBefore("=") to it.substringAfter("=", "") }
        ?: emptyMap()

fun envObrigatoria(nome: String): String {
    val valor = envDoApp[nome]?.trim().orEmpty()
    if (valor.isEmpty()) {
        val aviso = "Falta $nome no .env. Rode com --dart-define-from-file=.env"
        // Sem `dart-defines` o build não veio do Flutter (ex.: `./gradlew lint`): só avisa.
        if (project.findProperty("dart-defines") != null) throw GradleException(aviso)
        logger.warn(aviso)
    }
    return valor
}

dependencies {
  implementation(platform("com.google.firebase:firebase-bom:35.2.0"))
  implementation("com.google.firebase:firebase-analytics")

  // Add the dependencies for any other desired Firebase products
  // https://firebase.google.com/docs/android/setup#available-libraries
}

android {
    namespace = "br.com.janilso.planejamentofinanceiro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "br.com.janilso.planejamentofinanceiro"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        resValue("string", "google_app_id", envObrigatoria("FIREBASE_APP_ID"))
        resValue("string", "google_api_key", envObrigatoria("FIREBASE_API_KEY"))
        resValue("string", "google_crash_reporting_api_key", envObrigatoria("FIREBASE_API_KEY"))
        resValue("string", "gcm_defaultSenderId", envObrigatoria("FIREBASE_MESSAGING_SENDER_ID"))
        resValue("string", "project_id", envObrigatoria("FIREBASE_PROJECT_ID"))
        resValue("string", "google_storage_bucket", envObrigatoria("FIREBASE_STORAGE_BUCKET"))
        resValue("string", "default_web_client_id", envObrigatoria("GOOGLE_WEB_CLIENT_ID"))
    }

    buildFeatures {
        resValues = true
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // O lintVital do release quebra dentro do próprio Lint (NoSuchMethodError no
    // módulo firebase_core) e impede gerar o APK. Rode `./gradlew lint` à parte.
    lint {
        checkReleaseBuilds = false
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
