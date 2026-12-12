allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Place build outputs under the root project's build directory
buildDir = rootProject.projectDir.parentFile.resolve("build")

subprojects {
    // Each subproject will have its outputs inside the root build directory
    buildDir = rootProject.buildDir.resolve(project.name)
    // Ensure :app is evaluated first when needed
    evaluationDependsOn(":app")

    fun configureNdk(proj: Project) {
        if (proj.plugins.hasPlugin("com.android.library") || proj.plugins.hasPlugin("com.android.application")) {
            val android = proj.extensions.findByName("android")
            if (android is com.android.build.gradle.BaseExtension) {
                android.ndkVersion = "28.2.13676358"
            }
        }
    }

    if (state.executed) {
        configureNdk(this)
    } else {
        afterEvaluate {
            configureNdk(this)
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.buildDir)
}
