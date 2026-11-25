#!/bin/zsh
# build-ios.sh
# SkipZone Comms, Phase 0: build libopus.a and librade.a for iPhone (arm64, iOS 18+)
# from the rade_c source in vendor/rade_c. Created 2026-11-15.
#
# What it does (Python analogy: like building a wheel for a different platform):
#   1. Copies the already-patched Opus source (with its model data) from the macOS build.
#   2. Configures and builds Opus for the iPhone SDK -> out/libopus.a
#   3. Compiles rade_c's library files for the iPhone SDK -> out/librade.a
#   4. Copies rade_c's headers to out/include and checks the results.
#
# It never changes anything in vendor/. Everything it makes lives in Spikes/ios-build/work and /out.
# Prerequisite: the macOS build in vendor/rade_c/build has run once (it downloads and patches Opus).
# Run:  zsh Spikes/ios-build/build-ios.sh   (from the SkipZoneComms folder, or anywhere)

set -euo pipefail

# ---------- paths ----------
SCRIPT_DIR="${0:A:h}"                     # .../SkipZoneComms/Spikes/ios-build
PROJECT_DIR="${SCRIPT_DIR:h:h}"           # .../SkipZoneComms
RADE_DIR="$PROJECT_DIR/vendor/rade_c"
OPUS_SRC="$RADE_DIR/build/build_opus-prefix/src/build_opus"
WORK="$SCRIPT_DIR/work"                   # scratch (safe to delete)
OUT="$SCRIPT_DIR/out"                     # results the app will link
MIN_IOS="18.0"
JOBS="$(sysctl -n hw.logicalcpu)"

# ---------- Apple's iPhone toolchain ----------
# Ask Xcode for the iPhone SDK and its tools by full path, so Homebrew's GNU libtool
# (if its gnubin folder is still on PATH) can't sneak in.
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CC="$(xcrun --sdk iphoneos -f clang)"
APPLE_LIBTOOL="$(xcrun --sdk iphoneos -f libtool)"
ARCH_FLAGS=(-arch arm64 -isysroot "$SDK" -miphoneos-version-min=$MIN_IOS)

echo "==> SDK: $SDK"
echo "==> Compiler: $CC"

# ---------- 1/4 check inputs ----------
echo "==> 1/4 Checking inputs"
if [[ ! -d "$OPUS_SRC/dnn" ]]; then
  echo "ERROR: $OPUS_SRC not found. Run the macOS build in vendor/rade_c/build first."
  exit 1
fi
if [[ ! -f "$OPUS_SRC/dnn/fargan_data.c" ]]; then
  echo "ERROR: Opus model data (dnn/fargan_data.c) missing. Re-run the macOS build."
  exit 1
fi

# ---------- 2/4 Opus for iPhone ----------
echo "==> 2/4 Building libopus.a for iPhone (arm64)"
rm -rf "$WORK"
mkdir -p "$WORK" "$OUT/include"
# CHANGED 2026-11-15: cp -Rp failed on libtool's .libs symlinks ("Too many levels of symbolic links").
# rsync copies the source tree with timestamps kept (so autotools don't re-run) and skips the
# macOS build products, which we don't want anyway.
rsync -a \
  --exclude '.libs' --exclude '*.o' --exclude '*.lo' --exclude '*.la' --exclude '*.lai' --exclude '*.a' \
  "$OPUS_SRC/" "$WORK/opus/"
cd "$WORK/opus"
make distclean >/dev/null 2>&1 || true   # forget the macOS configuration

# Same Opus options rade_c uses (cmake/BuildOpus.cmake), aimed at the iPhone SDK.
./configure \
  --host=aarch64-apple-darwin --build="$(./config.guess)" \
  --with-pic --enable-osce --enable-dred \
  --disable-shared --disable-doc --disable-extra-programs \
  CC="$CC" \
  CFLAGS="${ARCH_FLAGS[*]} -O2" \
  LDFLAGS="${ARCH_FLAGS[*]}"
make -j"$JOBS"
cp .libs/libopus.a "$OUT/libopus.a"

# ---------- 3/4 RADE for iPhone ----------
echo "==> 3/4 Building librade.a for iPhone (arm64)"
OBJ="$WORK/rade_obj"
mkdir -p "$OBJ"

# Same file list as the 'rade' library in vendor/rade_c/src/CMakeLists.txt.
RADE_SOURCES=(
  rade_api.c rade_enc.c rade_dec.c rade_enc_data.c rade_dec_data.c
  rade_dsp.c rade_ofdm.c rade_bpf.c rade_acq.c rade_tx.c rade_rx.c
  rade_enc_v2.c rade_dec_v2.c rade_sync.c rade_enc_v2_data.c rade_dec_v2_data.c rade_sync_data.c
  rade_v2_ofdm.c rade_tx_v2.c rade_rx_v2.c
)

# Include order mirrors the CMake build: Opus folders first, then rade_c/src.
INCLUDES=(
  -I"$WORK/opus/dnn" -I"$WORK/opus/celt" -I"$WORK/opus/include" -I"$WORK/opus"
  -I"$RADE_DIR/src"
)

# CMake "Release" = -O3 -DNDEBUG; C11 with GNU extensions (CMake's default).
CFLAGS_RADE=("${ARCH_FLAGS[@]}" -std=gnu11 -O3 -DNDEBUG -fPIC -DIS_BUILDING_RADE_API=1)

for src in "${RADE_SOURCES[@]}"; do
  echo "   CC $src"
  "$CC" "${CFLAGS_RADE[@]}" "${INCLUDES[@]}" -c "$RADE_DIR/src/$src" -o "$OBJ/${src:r}.o"
done

# Optional: our own small C helpers (e.g. a file decoder for the test app) get built into librade.a too.
for src in "$SCRIPT_DIR"/helpers/*.c(N); do
  echo "   CC helpers/${src:t}"
  "$CC" "${CFLAGS_RADE[@]}" "${INCLUDES[@]}" -c "$src" -o "$OBJ/helper_${${src:t}:r}.o"
done

# ADDED 2026-11-25: freedv-backend's BSD callsign decoder (C++20), copied into helpers/freedv_backend/.
# helpers/ is on the include path so "../util/logging/ulog.h" finds our no-op logging stand-in.
CXX="$(xcrun --sdk iphoneos -f clang++)"
for src in "$SCRIPT_DIR"/helpers/freedv_backend/*.cpp(N); do
  echo "   CXX helpers/freedv_backend/${src:t}"
  "$CXX" "${ARCH_FLAGS[@]}" -std=c++20 -O2 -DNDEBUG -fPIC "${INCLUDES[@]}" -I"$SCRIPT_DIR/helpers" \
    -c "$src" -o "$OBJ/fdvb_${${src:t}:r}.o"
done

"$APPLE_LIBTOOL" -static -o "$OUT/librade.a" "$OBJ"/*.o
cp "$RADE_DIR"/src/*.h "$OUT/include/"
for h in "$SCRIPT_DIR"/helpers/*.h(N); do cp "$h" "$OUT/include/"; done

# ---------- 4/4 check results ----------
echo "==> 4/4 Checking results"
for lib in libopus.a librade.a; do
  echo "   $lib: $(lipo -info "$OUT/$lib" 2>&1 | sed 's/.*: //')  ($(du -h "$OUT/$lib" | cut -f1))"
done
echo "   Platform check (should say 'platform 2' = iOS):"
# CHANGED 2026-11-15: "|| true" so grep stopping early (SIGPIPE to otool) doesn't end the script before "Done".
xcrun otool -l "$OUT/librade.a" | grep -m1 -A3 LC_BUILD_VERSION | sed 's/^/     /' || true
echo "==> Done. Libraries and headers are in: $OUT"
