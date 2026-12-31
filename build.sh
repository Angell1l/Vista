#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
export COPYFILE_DISABLE=1
version=6.4
mkdir -p .build
work=$(mktemp -d "$PWD/.build/build.XXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/Vista.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources" "$work/Icon.iconset"

swiftc -parse-as-library Tools/DockIcon.swift -o "$work/render"
"$work/render" "$work/Icon.png"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=""
        if (( scale == 2 )); then suffix="@2x"; fi
        sips -Z $((scale*size)) "$work/Icon.png" --out "$work/Icon.iconset/icon_${size}x${size}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$work/Icon.iconset" -o "$app/Resources/VistaMark.icns"
mkdir -p "$app/Resources/Art"
cp Art/*.(png|jpg|mp4) "$app/Resources/Art/"
cat > "$app/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Vista</string>
<key>CFBundleName</key><string>Vista</string>
<key>CFBundleIdentifier</key><string>io.github.angell1l.Vista</string>
<key>CFBundleIconFile</key><string>VistaMark</string>
<key>CFBundleVersion</key><string>$version</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
EOF
for arch in arm64 x86_64; do
    swiftc -O -whole-module-optimization -swift-version 5 -target "$arch-apple-macos26.0" \
        -module-name Vista -file-prefix-map "$PWD"=. Sources/*.swift -o "$work/$arch"
done
lipo -create "$work/arm64" "$work/x86_64" -output "$app/MacOS/Vista"
codesign --force --sign - "$work/Vista.app"
codesign --verify --strict --deep "$work/Vista.app"
if [[ -d .build/Vista.app ]]; then mv .build/Vista.app "$work/previous.app"; fi
mv "$work/Vista.app" .build/
echo "Built .build/Vista.app"
