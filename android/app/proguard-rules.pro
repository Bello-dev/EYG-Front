# Play Core is referenced by the in-app update plugin.
-dontwarn com.google.android.play.core.**

# Firebase / Crashlytics
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Gson (used by some plugins)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**

# WorkManager creates WorkDatabase_Impl through reflection. R8 removed the
# empty constructor, so Android kills the process before the first screen.
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
