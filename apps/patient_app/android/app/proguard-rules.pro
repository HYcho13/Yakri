# google_mlkit_text_recognition compiles against every optional script model.
# YakRi bundles only the Korean model, so R8 must ignore references to the
# intentionally absent Chinese, Devanagari, and Japanese option classes.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions$Builder
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions

# Kakao Maps SDK uses native bindings and reflective map classes.
-keep class com.kakao.vectormap.** { *; }
-keep interface com.kakao.vectormap.**
