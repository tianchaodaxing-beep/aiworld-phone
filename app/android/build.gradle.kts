allprojects {
    repositories {
        // Flutter engine artifacts live only on Flutter's storage. Without this filter Gradle asks
        // google() and mavenCentral() first, and a 429 from Maven Central fails the build before
        // the Flutter repository is reached (v1.4.8 and v1.4.9 release runs).
        exclusiveContent {
            forRepository {
                maven {
                    val storage = System.getenv("FLUTTER_STORAGE_BASE_URL") ?: "https://storage.googleapis.com"
                    url = uri("$storage/download.flutter.io")
                }
            }
            filter { includeGroup("io.flutter") }
        }
        if (System.getenv("DSH_MAVEN_MIRRORS") != "0") {
            maven { url = uri("https://maven.aliyun.com/repository/google") }
            maven { url = uri("https://maven.aliyun.com/repository/central") }
        }
        google()
        mavenCentral()
        // libadb-android (不打扰模式 self-ADB path) is published on JitPack only.
        maven { url = uri("https://jitpack.io") }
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
