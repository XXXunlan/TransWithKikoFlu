#!/usr/bin/env bash
# Linux development checks only. iOS packaging stays on the macOS runner.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-check}
case "$mode" in
  setup|core|check) ;;
  *) echo "Usage: bash scripts/cloud.sh [setup|core|check]" >&2; exit 2 ;;
esac

export CI=true FLUTTER_SUPPRESS_ANALYTICS=true
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
version=$(python3 -c 'import json; print(json.load(open(".fvmrc"))["flutter"])')
cache="${XDG_CACHE_HOME:-$HOME/.cache}/transwithkikoflu"
sdk="$cache/flutter-$version"
if [[ "$mode" == setup && ! -x "$sdk/bin/flutter" ]]; then
  mkdir -p "$cache"
  staging=$(mktemp -d "$cache/install.XXXXXXXX")
  trap 'rm -rf -- "$tmp" "$staging"' EXIT
  git clone --depth 1 --branch "$version" https://github.com/flutter/flutter.git "$staging/flutter"
  mv -T "$staging/flutter" "$sdk"
fi
if [[ -x "$sdk/bin/flutter" ]]; then
  export PATH="$sdk/bin:$PATH"
fi
if [[ "$mode" == setup ]]; then
  flutter --version
  flutter pub get
fi

# The core tests import only the Dart SDK and this project's own sources.
python3 - "$tmp/packages.json" <<'PY'
import json, pathlib, sys
package = {"name": "kikoeru_flutter", "rootUri": pathlib.Path.cwd().as_uri() + "/",
           "packageUri": "lib/", "languageVersion": "3.12"}
pathlib.Path(sys.argv[1]).write_text(json.dumps({"configVersion": 2, "packages": [package]}))
PY
"${CXX:-c++}" -std=c++17 tools/rice_window_test.cpp -o "$tmp/window"
"$tmp/window"
for test in tools/rice_timeline_test.dart tools/rice_download_test.dart; do
  echo "Running $test"
  dart --enable-asserts --packages="$tmp/packages.json" "$test"
done
if [[ "$mode" == core ]]; then
  echo "Core checks passed. Flutter checks were not requested."
  exit 0
fi
if [[ ! -f .dart_tool/package_config.json ]] || ! command -v flutter >/dev/null; then
  echo "Flutter or project dependencies missing. Run bash scripts/cloud.sh setup first." >&2
  exit 1
fi
dart analyze lib/src/rice lib/src/fork test/rice_playback_test.dart \
  lib/src/screens/audio_player_screen.dart lib/src/widgets/mini_player.dart \
  lib/src/widgets/player/lyric_display_widget.dart
flutter test --no-pub test/rice_playback_test.dart
