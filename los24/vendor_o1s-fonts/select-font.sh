#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Macktherealonereally
# SPDX-License-Identifier: Apache-2.0
#
# Host-side helper: pick the system font on a connected o1s (USB/wireless adb).
#   ./select-font.sh inter|manrope|default     (default = Google Sans Flex)
#   ./select-font.sh status
# Writes the "android.theme.customization.font" key of
# Settings.Secure theme_customization_overlay_packages (the JSON SystemUI's
# ThemeOverlayController applies), keeping the existing colour/theme keys.
set -euo pipefail
KEY=android.theme.customization.font
case "${1:-}" in
  inter)   PKG=org.o1s.overlay.font.inter ;;
  manrope) PKG=org.o1s.overlay.font.manrope ;;
  default) PKG= ;;
  status)  adb shell settings get secure theme_customization_overlay_packages
           adb shell cmd overlay list android | grep -i font || true; exit 0 ;;
  *) echo "usage: $0 inter|manrope|default|status" >&2; exit 1 ;;
esac
cur=$(adb shell settings get secure theme_customization_overlay_packages | tr -d '\r')
new=$(CUR="$cur" KEY="$KEY" PKG="$PKG" python3 -c '
import json, os
c = os.environ["CUR"]
d = json.loads(c) if c not in ("", "null") else {}
if os.environ["PKG"]: d[os.environ["KEY"]] = os.environ["PKG"]
else: d.pop(os.environ["KEY"], None)
print(json.dumps(d, separators=(",", ":")))')
adb shell settings put secure theme_customization_overlay_packages "'$new'"
echo "set: $new"
