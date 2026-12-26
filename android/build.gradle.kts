allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val flutterApkOutDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
val newBuildDir: Directory =
    layout.buildDirectory.dir(
        "${System.getProperty("user.home")}/.gradle/flutter-builds/mock_interviews_system-main"
    ).get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

project(":app") {
    tasks.matching { it.name.startsWith("assemble") }.configureEach {
        doLast {
            copy {
                from(newBuildDir.dir("app/outputs/flutter-apk"))
                into(flutterApkOutDir.dir("app/outputs/flutter-apk"))
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
