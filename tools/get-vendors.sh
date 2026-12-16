#!/bin/sh
# Fetch the Android export plugin pinned to this project's Godot version.
set -eu
cd "$(dirname "$0")/.."
if [ -e addons/godotopenxrvendors ]; then
  echo "Found an existing OpenXR Vendors plugin. Check its version before exporting."
  exit 0
fi
mkdir -p .tools addons
dir=$(mktemp -d .tools/vendors.XXXXXX)
curl -fL --retry 2 -o "$dir/addon.zip" \
  https://github.com/GodotVR/godot_openxr_vendors/releases/download/5.2.1-stable/godotopenxrvendorsaddon.zip
echo "feeac18cae3274b007607ddd032bdf4aaf3f1f60cba13619b7d7e02019dee2f8  $dir/addon.zip" | shasum -a 256 -c -
unzip -q "$dir/addon.zip" 'asset/addons/*' -d "$dir"
mv "$dir/asset/addons/godotopenxrvendors" addons/
