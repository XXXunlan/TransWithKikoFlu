#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
dir=ios/Runner/Rice
if ! test -f "$dir/whisper.framework/whisper"; then
  curl -fsSL --retry 3 https://github.com/ggml-org/whisper.cpp/releases/download/v1.8.3/whisper-v1.8.3-xcframework.zip -o "$tmp/ios.zip"
  echo "a970006f256c8e689bc79e73f7fa7ddb8c1ed2703ad43ee48eb545b5bb6de6af  $tmp/ios.zip" | shasum -a 256 -c -
  unzip -oq "$tmp/ios.zip" '*/ios-arm64/whisper.framework/*' -d "$tmp"
  cp -R "$tmp/build-apple/whisper.xcframework/ios-arm64/whisper.framework" "$dir/"
fi
if ! test -f "$dir/Speech.dat"; then
  curl --retry 3 -fsSL https://raw.githubusercontent.com/lycs-selling-doors/asmr-segmenter/fff8915d614b5eea26647243d9d602de23c17c81/exports/asmr_tiny_crnn_v3_r18_final.onnx -o "$tmp/vad.onnx"
  python3 -m venv "$tmp/venv"
  "$tmp/venv/bin/python" -m pip install -q 'numpy==2.2.6' 'onnx==1.19.1'
  "$tmp/venv/bin/python" tools/pack_vad.py "$tmp/vad.onnx"
fi
test "$(wc -c < "$dir/Speech.dat" | tr -d ' ')" = 848440
