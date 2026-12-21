allprojects {
    repositories {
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

// Los plugins declaran su propio compileSdk (file_picker usa 34) y no heredan el
// de la app, pero AndroidX exige 36+. Se fuerza en cada subproyecto antes de que
// AGP cree las variantes.
subprojects {
    afterEvaluate {
        val android = extensions.findByName("android") ?: return@afterEvaluate
        val methods = android.javaClass.methods
        val setter =
            methods.firstOrNull { it.name == "setCompileSdk" && it.parameterCount == 1 }
                ?: methods.firstOrNull { it.name == "compileSdkVersion" && it.parameterCount == 1 }
        setter?.invoke(android, 36)
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
