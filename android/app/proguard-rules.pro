# ML Kit's WorkManager uses Room 2.2.5. Its consumer rules keep the class
# name but R8 also needs the constructor called reflectively during startup.
-keep class androidx.work.impl.WorkDatabase_Impl {
    public <init>();
}

# These legacy SDK rules keep class names but omit constructors. Component
# discovery and WorkManager instantiate their implementations by reflection.
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}
-keep class * extends androidx.work.InputMerger {
    public <init>();
}

# ML Kit digital ink 19.0.0 overrides setSeed. Random's constructor calls
# it before the subclass sets its initialized flag. Without this rule R8
# folds the flag to true and opening handwriting crashes in release builds.
-keep class com.google.android.gms.internal.mlkit_vision_digital_ink.** extends java.util.Random {
    *;
}
