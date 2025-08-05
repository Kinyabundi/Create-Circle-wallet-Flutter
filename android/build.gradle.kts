allprojects {
    repositories {
        google()
        mavenCentral()
        
        // Circle SDK Repository
        maven {
            name = "GitHubPackages"
            url = uri("https://maven.pkg.github.com/circlefin/w3s-android-sdk")
            credentials {
                val properties = java.util.Properties()
                val localPropertiesFile = rootProject.file("local.properties")
                if (localPropertiesFile.exists()) {
                    properties.load(localPropertiesFile.inputStream())
                }
                username = properties.getProperty("pwsdk.maven.username") ?: ""
                password = properties.getProperty("pwsdk.maven.password") ?: ""
            }
        }
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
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