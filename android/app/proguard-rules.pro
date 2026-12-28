# Flutter JNI callbacks and generated plugin registration.
-keep class io.flutter.embedding.engine.FlutterJNI { *; }
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keepclasseswithmembernames,includedescriptorclasses class * { native <methods>; }
# Preserve reflected generic signatures, annotations and retrace information.
-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*,SourceFile,LineNumberTable
# Firebase components are discovered from manifest metadata.
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }
-keep class * extends com.google.firebase.messaging.FirebaseMessagingService { *; }
# Play Services and Android HTTP clients ship consumer rules. Supabase and
# JSON models are compiled by Dart AOT, outside R8's Java class graph.
