# Keep Google Mobile Ads & UMP classes
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.ump.** { *; }

# Keep Room, WorkManager & Startup classes (used via reflection by Google Mobile Ads SDK)
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.room.** { *; }
-keep class androidx.work.** { *; }
-keep class androidx.startup.** { *; }

# Keep Google Play Billing / In-App Purchase classes
-keep class com.android.billingclient.** { *; }

# Keep Flutter wrapper classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Flutter references optional Play Core deferred component classes that are unused here
-dontwarn com.google.android.play.core.**
