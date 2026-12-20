// بس عشان نقدر نستعمل KotlinCompile تحت (النسخة معرّفة بـ settings.gradle.kts)
plugins {
    id("org.jetbrains.kotlin.android") apply false
}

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
// tflite_flutter (من مكتبة التعرّف على الوجه) بيبني Java بنسخة 11 بس Kotlin بنسخة 21
// (نسخة الـ JDK) ← Gradle بيوقّف البناء. منخلي Kotlin تبعه 11 متل Java.
subprojects {
    if (name == "tflite_flutter") {
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
            compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        }
    }
}
// flutter_local_notifications بيطلب compileSdk = 37 ("android-37")، والـ SDK المنزّل
// اسمه "android-37.0" ← منخلّيه يبني على نفس المنصة بالاسم الصحيح.
subprojects {
    if (name == "flutter_local_notifications") {
        afterEvaluate {
            (extensions.getByName("android") as com.android.build.gradle.BaseExtension)
                .compileSdkVersion("android-37.0")
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
