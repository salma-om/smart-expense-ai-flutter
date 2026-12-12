// Miroirs Maven prioritaires (mêmes raisons que settings.gradle.kts) :
// c'est ici que :sqflite_android résout son « classpath » (AGP 8.13.1), qui
// échoue sur dl.google.com avec « Read timed out ».
buildscript {
    repositories {
        maven { url = uri("https://maven.google.com/") }
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        google()
        mavenCentral()
    }
}

subprojects {
    buildscript {
        repositories {
            maven { url = uri("https://maven.google.com/") }
            maven { url = uri("https://maven.aliyun.com/repository/google") }
            google()
            mavenCentral()
        }
    }
}

allprojects {
    repositories {
        maven { url = uri("https://maven.google.com/") }
        maven { url = uri("https://maven.aliyun.com/repository/google") }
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
