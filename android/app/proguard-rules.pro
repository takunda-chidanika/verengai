# PDFium is reached through JNI from the pdfrx plugin, so its entry points have no visible callers
# for R8 to find. Without this the release build strips them and every PDF fails to open.
-keep class io.github.espresso3389.pdfrx.** { *; }

# Flutter's own embedding.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
