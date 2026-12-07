pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        // 项目级 Maven 镜像：只作用于本工程，不依赖 ~/.gradle 的全局配置。
        // 如需临时关闭（例如海外网络环境），设置环境变量 JINGTING_DISABLE_ALIYUN_MIRROR=1。
        if (System.getenv("JINGTING_DISABLE_ALIYUN_MIRROR") != "1") {
            listOf(
                "https://maven.aliyun.com/repository/google",
                "https://maven.aliyun.com/repository/public",
                "https://maven.aliyun.com/repository/gradle-plugin",
            ).forEach { mirrorUrl -> maven { url = uri(mirrorUrl) } }
        }
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
