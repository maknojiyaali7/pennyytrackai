# Flutter Proguard Rules for Minimum App Size & Code Shrinking
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**
-keep class com.pennyytrackai.** { *; }
-dontwarn sqflite.**
