#!/usr/bin/env bash
# Invoked only after staging the pinned EOSG packages. Use Gradle for AndroidX,
# JNI startup and DEX merging, then the usual Quest manifest/zipalign/signing.
set -euo pipefail
project="$1"
build="$project/android/build"
mkdir -p "$build"
version=4.7.2.stable
unzip -qo "$HOME/.local/share/godot/export_templates/$version/android_source.zip" -d "$build"
printf '%s\n' "$version" > "$project/android/.build_version"
chmod +x "$build/gradlew"
touch "$project/android/.gdignore"
mkdir -p "$build/libs" "$build/res/values"
cp "$project"/addons/epic-online-services-godot/bin/android/*.aar "$build/libs/"
java="$(find "$build/src" -name GodotApp.java -print -quit)"
test -n "$java"
cat > "$(dirname "$java")/EOSGAndroidPlugin.java" <<'JAVA'
package com.godot.game;
import android.app.Activity;
import android.view.View;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import com.epicgames.mobile.eossdk.EOSSDK;

public final class EOSGAndroidPlugin extends GodotPlugin {
    static { System.loadLibrary("EOSSDK"); }
    public EOSGAndroidPlugin(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "EOSG"; }
    @Override public View onMainCreate(Activity activity) {
        EOSSDK.init(activity);
        return null;
    }
}
JAVA
python3 - "$build" <<'PY'
import sys
from pathlib import Path
root = Path(sys.argv[1])
# Use the same Central mirror as the Quest OpenXR and Godot downloads.
for script in root.rglob("*.gradle"):
    content = script.read_text()
    if "mavenCentral()" in content:
        script.write_text(content.replace("mavenCentral()", """
        maven { url "https://maven-central.storage-download.googleapis.com/maven2/" }
        mavenCentral()"""))
p = root / "build.gradle"
s = p.read_text()
idx = s.index("\ndependencies {") + len("\ndependencies {")
s = s[:idx] + """
    implementation files('libs/eossdk-StaticSTDC-release.aar')
    implementation 'androidx.appcompat:appcompat:1.5.1'
    implementation 'androidx.constraintlayout:constraintlayout:2.1.4'
    implementation 'androidx.security:security-crypto:1.0.0'
    implementation 'androidx.browser:browser:1.4.0'
    implementation 'androidx.webkit:webkit:1.7.0'
    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.3'
""" + s[idx:]
s = s.replace("buildToolsVersion versions.buildTools", 'buildToolsVersion "36.0.0"')
p.write_text(s.replace("compileOptions {", "compileOptions {\n        coreLibraryDesugaringEnabled true", 1))
config = (root.parent.parent / "project.godot").read_text()
client = config.split('credentials/client_id="',1)[1].split('"',1)[0]
(root / "res/values/eosg.xml").write_text('<resources><string name="eos_login_protocol_scheme">eos.' + client.lower() + '</string></resources>')
PY
