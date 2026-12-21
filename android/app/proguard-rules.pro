# flutter_local_notifications 18 reads persisted alarms with Gson in its
# receivers, including on reboot when no Flutter engine is running.
-keepattributes Signature,*Annotation*,InnerClasses,EnclosingMethod
-keep,allowobfuscation class com.google.gson.reflect.TypeToken
-keep,allowobfuscation class com.dexterous.flutterlocalnotifications.** extends com.google.gson.reflect.TypeToken
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
