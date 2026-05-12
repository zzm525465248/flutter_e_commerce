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
        val androidExt = extensions.findByName("android") ?: return@afterEvaluate
        try {
            val getNamespace =
                androidExt.javaClass.methods.firstOrNull { it.name == "getNamespace" && it.parameterCount == 0 }
            val setNamespace =
                androidExt.javaClass.methods.firstOrNull { it.name == "setNamespace" && it.parameterCount == 1 }

            if (getNamespace != null && setNamespace != null) {
                val current = getNamespace.invoke(androidExt) as? String
                if (current.isNullOrBlank()) {
                    val namespace =
                        if (project.name == "isar_flutter_libs") "dev.isar.isar_flutter_libs" else "com.${project.name}"
                    setNamespace.invoke(androidExt, namespace)
                    println("已为模块 ${project.path} 自动补齐 namespace=$namespace")
                }
            }
        } catch (e: Exception) {
            println("为模块 ${project.path} 自动补齐 namespace 失败: ${e.message}")
        }

        if (project.name == "isar_flutter_libs") {
            val manifestFile = project.file("src/main/AndroidManifest.xml")
            if (manifestFile.exists()) {
                try {
                    val original = manifestFile.readText()
                    val patched = original.replace(
                        Regex("""<manifest([^>]*?)\s+package="[^"]+"([^>]*?)>"""),
                        "<manifest$1$2>",
                    )

                    val outDir = project.layout.buildDirectory.dir("patchedManifest").get().asFile
                    if (!outDir.exists()) {
                        outDir.mkdirs()
                    }
                    val outFile = outDir.resolve("AndroidManifest.xml")
                    outFile.writeText(patched)

                    val getSourceSets =
                        androidExt.javaClass.methods.firstOrNull { it.name == "getSourceSets" && it.parameterCount == 0 }
                    val sourceSets = getSourceSets?.invoke(androidExt) ?: return@afterEvaluate

                    val getByName =
                        sourceSets.javaClass.methods.firstOrNull { it.name == "getByName" && it.parameterCount == 1 }
                    val mainSet = getByName?.invoke(sourceSets, "main") ?: return@afterEvaluate

                    val getManifest =
                        mainSet.javaClass.methods.firstOrNull { it.name == "getManifest" && it.parameterCount == 0 }
                    val manifest = getManifest?.invoke(mainSet) ?: return@afterEvaluate

                    val srcFile =
                        manifest.javaClass.methods.firstOrNull { it.name == "srcFile" && it.parameterCount == 1 }
                    srcFile?.invoke(manifest, outFile)

                    println("已为模块 ${project.path} 自动移除 Manifest 的 package 属性以兼容 AGP 8+")
                } catch (e: Exception) {
                    println("为模块 ${project.path} 自动处理 Manifest 失败: ${e.message}")
                }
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
