# Add project specific ProGuard rules here.
# By default, the flags in this file are appended to flags specified
# in the Flutter SDK.

# Keep ML Kit text recognition classes for all languages
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep class com.google.mlkit.vision.text.korean.** { *; }

# Ignorar avisos de classes de idiomas que não foram incluídas como dependências diretas
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Ignorar avisos de tipos de reflexão Java (comum em bibliotecas Google/Guava)
-dontwarn java.lang.reflect.AnnotatedType

# Keep Google Sign-In
-keep class com.google.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
