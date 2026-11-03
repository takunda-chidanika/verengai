# PDFium is reached through JNI from the pdfrx plugin, so its entry points have no visible callers
# for R8 to find. Without this the release build strips them and every PDF fails to open.
-keep class io.github.espresso3389.pdfrx.** { *; }

# Flutter's own embedding.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keeping all of io.flutter keeps its Play Store deferred-components support, which refers to the
# Play Core library. Verengai doesn't use deferred components and doesn't ship Play Core, so without
# this R8 fails the release build on the missing classes.
-dontwarn com.google.android.play.core.**
