# Flutter & Android embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# flutter_local_notifications scheduled receivers and models
-keep class com.dexterous.** { *; }

# Google Sign-In / Credential Manager / Play Services
-keep class com.google.android.gms.auth.** { *; }
-keep class androidx.credentials.** { *; }
-dontwarn com.google.errorprone.annotations.**

# Biometrics & Android Keystore / Tink (flutter_secure_storage)
-keep class androidx.biometric.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**

# ML Kit barcode scanner (mobile_scanner)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.vision.** { *; }

# Bonsoir mDNS
-keep class fr.skyost.bonsoir.** { *; }
