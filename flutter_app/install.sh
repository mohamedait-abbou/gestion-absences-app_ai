#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APK="$ROOT/build/app/outputs/flutter-apk/app-debug.apk"
if [[ ! -f "$APK" ]]; then
  echo "APK not found: $APK"
  echo "Build it first: flutter build apk --debug"
  exit 1
fi

ADB="${ANDROID_HOME:-$HOME/Android/Sdk}/platform-tools/adb"
if [[ ! -x "$ADB" ]]; then
  ADB="$(command -v adb || true)"
fi
if [[ -z "$ADB" || ! -x "$ADB" ]]; then
  echo "adb not found. Install Android SDK Platform Tools and set ANDROID_HOME."
  exit 1
fi

DEVICES=$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1 }')
if [[ -n "${ANDROID_SERIAL:-}" ]]; then
  if ! "$ADB" -s "$ANDROID_SERIAL" get-state >/dev/null 2>&1; then
    echo "ANDROID_SERIAL '$ANDROID_SERIAL' is not an authorized connected device."
    "$ADB" devices -l
    exit 1
  fi
  "$ADB" -s "$ANDROID_SERIAL" install -r "$APK"
  "$ADB" -s "$ANDROID_SERIAL" shell monkey -p com.gestion.absences 1
else
  if [[ -z "$DEVICES" ]]; then
    echo "No authorized phone found. Connect it with USB debugging enabled and accept the RSA prompt."
    "$ADB" devices -l
    exit 1
  fi
  if [[ "$(printf '%s\n' "$DEVICES" | wc -l)" -gt 1 ]]; then
    echo "More than one device found. Set ANDROID_SERIAL to choose one."
    "$ADB" devices -l
    exit 1
  fi
  "$ADB" install -r "$APK"
  "$ADB" shell monkey -p com.gestion.absences 1
fi
echo "Installed and launched Gestion Absences."
