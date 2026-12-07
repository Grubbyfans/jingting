import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 发布签名：由 ./scripts/setup-signing.sh 解密后写入 android/signing/local/（已被 .gitignore 忽略）。
// 这里只读取本地已解密的签名配置，绝不包含任何明文密码。
val signingLocalDir = rootProject.file("signing/local")
val signingPropertiesFile = signingLocalDir.resolve("signing.properties")
val signingProperties = Properties()
val hasSigningProperties = signingPropertiesFile.exists()
if (hasSigningProperties) {
    FileInputStream(signingPropertiesFile).use { signingProperties.load(it) }
}

val requiredSigningKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasCompleteSigning = hasSigningProperties &&
    requiredSigningKeys.all { !signingProperties.getProperty(it).isNullOrBlank() }

// 未初始化签名时，Release 构建必须明确失败，绝不静默回退到 Android Debug 证书。
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
if (releaseTaskRequested && !hasCompleteSigning) {
    throw GradleException(
        """
        |未找到可用的 Release 签名配置：${signingPropertiesFile.absolutePath}
        |请先在项目根目录执行一次：./scripts/setup-signing.sh
        |初始化后构建会自动复用本地签名，无需每次输入密码。
        """.trimMargin(),
    )
}

android {
    // namespace 保持原值，避免无意义地重构 Kotlin 源码包结构；
    // 对外包名由下方 productFlavors 的 applicationId 决定。
    namespace = "dev.pages.abts"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasCompleteSigning) {
            create("release") {
                val keystoreName = signingProperties.getProperty("storeFile")
                val keystoreFile = signingLocalDir.resolve(keystoreName)
                if (!keystoreFile.exists()) {
                    throw GradleException(
                        "签名文件不存在：${keystoreFile.absolutePath}\n请运行 ./scripts/setup-signing.sh 重新解密签名材料。",
                    )
                }
                storeFile = keystoreFile
                storePassword = signingProperties.getProperty("storePassword")
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // 只有本地签名有效时才允许 Release 构建（缺失时上方已直接失败）
            signingConfig = signingConfigs.findByName("release")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    flavorDimensions += "channel"
    productFlavors {
        // 正式版：静听
        create("prod") {
            dimension = "channel"
            applicationId = "com.yuezhou.jingting"
            manifestPlaceholders["appName"] = "静听"
        }
        // 测试版：静听测试版（与正式版包名不同，可同时安装、数据互不影响）
        // 注：AGP 不允许 flavor 名称以 test 开头，故内部命名为 beta。
        create("beta") {
            dimension = "channel"
            applicationId = "com.yuezhou.jingting.test"
            manifestPlaceholders["appName"] = "静听测试版"
        }
    }
}

flutter {
    source = "../.."
}
