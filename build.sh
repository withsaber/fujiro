#!/bin/bash
# Build Fujiro.app from Sources/*.swift + Resources/Info.plist
# Universal binary (Apple Silicon + Intel). No Xcode UI required.
# Run from the Fujiro/ directory.
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="Fujiro"
BUILD_DIR="build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
CONTENTS="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS}/MacOS"
RES_DIR="${CONTENTS}/Resources"

rm -rf "${BUILD_DIR}"
mkdir -p "${MACOS_DIR}" "${RES_DIR}"

SOURCES=(Sources/*.swift)
FRAMEWORKS=(-framework SwiftUI -framework AppKit -framework Combine)

echo "Compiling ${#SOURCES[@]} Swift files (universal binary)..."

# Build arm64 (Apple Silicon)
swiftc -O \
    -target arm64-apple-macos13.0 \
    "${FRAMEWORKS[@]}" \
    -o "${BUILD_DIR}/${APP_NAME}-arm64" \
    "${SOURCES[@]}"

# Build x86_64 (Intel) — fails gracefully if cross-compile is unavailable
if swiftc -O \
    -target x86_64-apple-macos13.0 \
    "${FRAMEWORKS[@]}" \
    -o "${BUILD_DIR}/${APP_NAME}-x86_64" \
    "${SOURCES[@]}" 2>/dev/null; then
    echo "✅ Both architectures compiled — creating universal binary"
    lipo -create -output "${MACOS_DIR}/${APP_NAME}" \
        "${BUILD_DIR}/${APP_NAME}-arm64" \
        "${BUILD_DIR}/${APP_NAME}-x86_64"
    rm "${BUILD_DIR}/${APP_NAME}-arm64" "${BUILD_DIR}/${APP_NAME}-x86_64"
else
    echo "⚠️  x86_64 cross-compile unavailable — building arm64 only"
    mv "${BUILD_DIR}/${APP_NAME}-arm64" "${MACOS_DIR}/${APP_NAME}"
fi

cp Resources/Info.plist "${CONTENTS}/Info.plist"

# PkgInfo so Launch Services recognizes it as an app
printf 'APPL????' > "${CONTENTS}/PkgInfo"

# Ad-hoc sign so Gatekeeper lets it run locally
codesign --force --deep --sign - "${APP_DIR}" >/dev/null 2>&1 || true

echo ""
echo "Built: ${APP_DIR}"
ARCH=$(lipo -archs "${MACOS_DIR}/${APP_NAME}" 2>/dev/null || echo "arm64")
echo "Architectures: ${ARCH}"
echo "Run with: open '${APP_DIR}'"
