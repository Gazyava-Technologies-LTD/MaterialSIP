# Keep Flutter engine and embedding classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep MaterialSIP entry activity and PJSIP Oboe JNI audio device helper
-keep class io.github.cybertveu.materialsip.** { *; }
-keep class org.pjsip.** { *; }

# Keep JNI helper classes used by sqlite3 / package:jni
-keep class com.github.dart_lang.jni.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn org.checkerframework.**

# Flutter Play Store deferred components are optional and not used in MaterialSIP
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
