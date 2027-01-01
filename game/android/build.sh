#!/usr/bin/env bash
# Emberblood Android build: aapt2 -> javac -> d8 -> package -> apksigner.
# Termux: bash build.sh
# Needs: JDK 17+ (javac, keytool), aapt2, d8, apksigner, zip, plus an android.jar.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

BUILD="$ROOT/build"
ANDROID_JAR="${ANDROID_JAR:-$HOME/projects/waypilot/tools/android.jar}"
KEYSTORE="${KEYSTORE:-$ROOT/keys/emberblood.keystore}"
KEY_ALIAS="${KEY_ALIAS:-emberblood}"
KS_PASS="${KS_PASS:-emberblood123}"
VERSION_NAME="1.3.0"
VERSION_CODE="4"
OUT_APK="$BUILD/Emberblood-$VERSION_NAME.apk"
WEB_INDEX="$ROOT/../web/index.html"

mkdir -p "$BUILD" "$ROOT/keys" "$ROOT/assets"

if [ ! -f "$ANDROID_JAR" ]; then
    echo "android.jar not found at $ANDROID_JAR (set ANDROID_JAR=...)" >&2
    exit 1
fi

echo "==> assets"
cp "$WEB_INDEX" "$ROOT/assets/index.html"

echo "==> signing key"
if [ ! -f "$KEYSTORE" ]; then
    keytool -genkeypair -keystore "$KEYSTORE" -alias "$KEY_ALIAS" -keyalg RSA -keysize 2048 \
        -validity 10000 -storepass "$KS_PASS" -keypass "$KS_PASS" \
        -dname "CN=Emberblood, O=Ritmada, C=US" >/dev/null 2>&1
fi

echo "==> aapt2 compile + link"
rm -rf "$BUILD/gen" "$BUILD/classes" "$BUILD/dex" "$BUILD/res.zip" "$BUILD/base.apk" "$BUILD/unsigned.apk" "$OUT_APK" "$OUT_APK.idsig"
mkdir -p "$BUILD/gen" "$BUILD/classes" "$BUILD/dex"
aapt2 compile --dir res -o "$BUILD/res.zip"
aapt2 link -I "$ANDROID_JAR" --manifest AndroidManifest.xml -o "$BUILD/base.apk" \
    --java "$BUILD/gen" --min-sdk-version 28 --target-sdk-version 36 \
    --version-code "$VERSION_CODE" --version-name "$VERSION_NAME" \
    -A "$ROOT/assets" "$BUILD/res.zip"

echo "==> javac"
find src "$BUILD/gen" -name '*.java' > "$BUILD/sources.txt"
javac -source 8 -target 8 -Xlint:-options -bootclasspath "$ANDROID_JAR" \
    -d "$BUILD/classes" @"$BUILD/sources.txt"

echo "==> d8"
d8 --lib "$ANDROID_JAR" --min-api 28 --output "$BUILD/dex" \
    $(find "$BUILD/classes" -name '*.class')

echo "==> package"
cp "$BUILD/base.apk" "$BUILD/unsigned.apk"
(cd "$BUILD/dex" && zip -q -j "$BUILD/unsigned.apk" classes.dex)

echo "==> apksigner"
apksigner sign --ks "$KEYSTORE" --ks-pass "pass:$KS_PASS" --key-pass "pass:$KS_PASS" \
    --ks-key-alias "$KEY_ALIAS" --out "$OUT_APK" "$BUILD/unsigned.apk"
rm -f "$OUT_APK.idsig"

echo "==> verify"
apksigner verify --verbose --print-certs "$OUT_APK" | head -12
echo
echo "Built: $OUT_APK ($(wc -c < "$OUT_APK") bytes)"
