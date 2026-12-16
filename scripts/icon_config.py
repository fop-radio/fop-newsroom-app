#!/usr/bin/env python3
"""Print a flutter_launcher_icons config for ONE platform (android | ios | web).

Each CI job only has its own platform folder, and the tool crashes if asked
to write icons for a platform that isn't there.
"""
import sys

plat = sys.argv[1] if len(sys.argv) > 1 else ""
if plat not in ("android", "ios", "web"):
    sys.exit("usage: icon_config.py android|ios|web")

lines = ["flutter_launcher_icons:", '  image_path: "assets/icon/icon.png"']
lines.append(f"  android: {'true' if plat == 'android' else 'false'}")
lines.append(f"  ios: {'true' if plat == 'ios' else 'false'}")
if plat == "android":
    lines += [
        '  adaptive_icon_background: "#FFFFFF"',
        '  adaptive_icon_foreground: "assets/icon/icon_foreground.png"',
        "  min_sdk_android: 24",
    ]
if plat == "ios":
    lines += ["  remove_alpha_ios: true", '  background_color_ios: "#FFFFFF"']
if plat == "web":
    lines += [
        "  web:",
        "    generate: true",
        '    image_path: "assets/icon/icon.png"',
        '    background_color: "#FFFFFF"',
        '    theme_color: "#000E5B"',
    ]
print("\n".join(lines))
