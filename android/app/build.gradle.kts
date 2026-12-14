import java.io.File
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
var releaseStoreFile: File? = null
var releaseStorePassword: String? = null
var releaseKeyAlias: String? = null
var releaseKeyPassword: String? = null
val hasReleaseSigning = keystorePropertiesFile.exists()

if (hasReleaseSigning) {
    if (!keystorePropertiesFile.isFile) {
        throw GradleException(
            "android/key.properties exists but is not a regular file. " +
                "See docs/RELEASE_ANDROID.md for setup instructions.",
        )
    }
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
    val requiredKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missingKeys = requiredKeys.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    if (missingKeys.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing required key(s): ${missingKeys.joinToString(", ")}. " +
                "See docs/RELEASE_ANDROID.md for setup instructions.",
        )
    }

    val rawStoreFile = keystoreProperties.getProperty("storeFile").trim()
    val candidateStoreFile = File(rawStoreFile)
    val resolvedStoreFile =
        if (candidateStoreFile.isAbsolute) candidateStoreFile else rootProject.file(rawStoreFile)
    if (!resolvedStoreFile.isFile) {
        throw GradleException(
            "Keystore file specified by storeFile in android/key.properties does not exist: " +
                "${resolvedStoreFile.path}. See docs/RELEASE_ANDROID.md for setup instructions.",
        )
    }

    releaseStoreFile = resolvedStoreFile
    releaseStorePassword = keystoreProperties.getProperty("storePassword")
    releaseKeyAlias = keystoreProperties.getProperty("keyAlias").trim()
    releaseKeyPassword = keystoreProperties.getProperty("keyPassword")
}

android {
    namespace = "io.starnote.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.starnote.app"
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseSigning) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }
}

if (!hasReleaseSigning) {
    val appProjectPath = project.path
    gradle.taskGraph.whenReady {
        val runsReleaseTask = allTasks.any { task ->
            task.path.startsWith("$appProjectPath:") && task.name.contains("Release")
        }
        if (runsReleaseTask) {
            logger.warn(
                "WARNING: android/key.properties not found; Android release build is falling back " +
                    "to debug signing. Do NOT distribute a debug-signed APK or AAB. " +
                    "Copy android/key.properties.example to android/key.properties and see " +
                    "docs/RELEASE_ANDROID.md to configure release signing.",
            )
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
