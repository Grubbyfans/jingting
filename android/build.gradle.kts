// 项目级 Maven 镜像：只作用于本工程，优先解析失败时仍会回落到 google() / mavenCentral()。
val useAliyunMirror = System.getenv("JINGTING_DISABLE_ALIYUN_MIRROR") != "1"
val mirrorUrls = listOf(
    "https://maven.aliyun.com/repository/google",
    "https://maven.aliyun.com/repository/public",
    "https://maven.aliyun.com/repository/gradle-plugin",
)

allprojects {
    repositories {
        if (useAliyunMirror) {
            mirrorUrls.forEach { mirrorUrl -> maven { url = uri(mirrorUrl) } }
        }
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
