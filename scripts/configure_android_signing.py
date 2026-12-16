#!/usr/bin/env python3
"""Wire android/key.properties into the release build of the Gradle file
that `flutter create` generates (build.gradle.kts, Flutter 3.29+).

Without key.properties the release build keeps Flutter's default debug
signing. That's fine for test APKs, but Google Play rejects it.
"""
import pathlib
import re
import sys

app = pathlib.Path("android/app")
kts = app / "build.gradle.kts"
groovy = app / "build.gradle"

if kts.exists():
    src = kts.read_text()
    if "keystoreProperties" in src:
        print("Signing already configured.")
        sys.exit(0)
    imports = "import java.io.FileInputStream\nimport java.util.Properties\n\n"
    header = (
        "val keystoreProperties = Properties()\n"
        'val keystorePropertiesFile = rootProject.file("key.properties")\n'
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
        "}\n\n"
    )
    signing = (
        "    signingConfigs {\n"
        '        create("release") {\n'
        '            keyAlias = keystoreProperties["keyAlias"] as String\n'
        '            keyPassword = keystoreProperties["keyPassword"] as String\n'
        '            storeFile = file(keystoreProperties["storeFile"] as String)\n'
        '            storePassword = keystoreProperties["storePassword"] as String\n'
        "        }\n"
        "    }\n\n"
        "    buildTypes {"
    )
    # Kotlin script: imports first, then the properties after the plugins block
    src = re.sub(r"(plugins\s*\{.*?\n\}\n)", lambda m: m.group(1) + "\n" + header, src, count=1, flags=re.S)
    src = imports + src
    src = src.replace("    buildTypes {", signing, 1)
    src = src.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
    kts.write_text(src)
    print("Configured release signing in build.gradle.kts")
elif groovy.exists():
    sys.exit("Groovy build.gradle detected. Upgrade Flutter (3.29+ generates build.gradle.kts) or add signing manually.")
else:
    sys.exit("android/app build file not found. Run `flutter create` first.")
