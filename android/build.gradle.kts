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
    afterEvaluate {
        val androidExt = extensions.findByName("android")
        if (androidExt != null) {
            try {
                val current = androidExt.javaClass.methods
                    .firstOrNull { it.name == "getCompileSdk" && it.parameterCount == 0 }
                    ?.invoke(androidExt) as? Number
                if (current == null || current.toInt() < 36) {
                    val setter = androidExt.javaClass.methods.firstOrNull {
                        (it.name == "setCompileSdk" || it.name == "compileSdkVersion") &&
                            it.parameterCount == 1 &&
                            (it.parameterTypes[0] == Int::class.javaPrimitiveType ||
                                it.parameterTypes[0] == Integer::class.java)
                    }
                    setter?.invoke(androidExt, 36)
                }
            } catch (_: Exception) {
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
