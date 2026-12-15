#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

if command -v flutter >/dev/null 2>&1; then
  FLUTTER="$(command -v flutter)"
elif [[ -x "$HOME/flutter/bin/flutter" ]]; then
  FLUTTER="$HOME/flutter/bin/flutter"
else
  echo "Flutter SDK not found. Install Flutter and add it to PATH."
  exit 1
fi

if [[ -z "${ANDROID_HOME:-}" && -d "$HOME/Android/Sdk" ]]; then
  export ANDROID_HOME="$HOME/Android/Sdk"
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
fi

"$FLUTTER" pub get
"$FLUTTER" build apk --debug
"$ROOT/install.sh"
