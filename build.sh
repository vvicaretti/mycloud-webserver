#!/bin/sh
# build.sh — package webserver/ into a .bin installable on WD My Cloud OS5
#
# Prerequisites: Docker (runs the x86_64 packer under emulation on Apple Silicon)
#                network access (fetches Caddy and mksapkg-OS5, checksum-pinned)
# Usage:         ./build.sh
# Output:        WDMyCloudEX2100_webserver_<version>.bin
# Install via:   WD dashboard → Apps → "Install an app manually"

set -e
cd "$(dirname "$0")"

# Fetch the pinned mksapkg-OS5 packer if it's not here yet
# (WDCommunity/wdpksrc @ f72c74ad, sha256 62340b1d…)
if [ ! -x mksapkg-OS5 ]; then
    echo "Fetching mksapkg-OS5 ..."
    curl -fsSL -o mksapkg-OS5 \
      "https://raw.githubusercontent.com/WDCommunity/wdpksrc/f72c74ad046ce44fe0a86452e14f5c0eff3226b8/mksapkg-OS5"
    echo "62340b1d0eb0433fffa7ceb1a5b6d4886e69b93e6e60297b2f984f5f3557e67a  mksapkg-OS5" | shasum -a 256 -c -
    chmod +x mksapkg-OS5
fi

# Fetch the pinned Caddy binary (linux/armv7) unless a checksum-matching copy
# is already cached. Upstream publishes a signed checksums file; we verify
# the tarball against it before extracting.
CADDY_VERSION="2.11.9"
CADDY_TGZ="caddy_${CADDY_VERSION}_linux_armv7.tar.gz"
CACHE_DIR=".cache"
mkdir -p "$CACHE_DIR"
if [ ! -f "$CACHE_DIR/$CADDY_TGZ" ]; then
    echo "Fetching Caddy ${CADDY_VERSION} (linux/armv7) ..."
    curl -fsSL -o "$CACHE_DIR/$CADDY_TGZ" \
      "https://github.com/caddyserver/caddy/releases/download/v${CADDY_VERSION}/${CADDY_TGZ}"
fi
CADDY_EXPECTED="$(curl -fsSL \
  "https://github.com/caddyserver/caddy/releases/download/v${CADDY_VERSION}/caddy_${CADDY_VERSION}_checksums.txt" \
  | awk -v t="$CADDY_TGZ" '$2 == t {print $1}')"
[ -n "$CADDY_EXPECTED" ] || { echo "ERROR: no upstream checksum for $CADDY_TGZ" >&2; exit 1; }
echo "${CADDY_EXPECTED}  ${CACHE_DIR}/$CADDY_TGZ" | shasum -a 256 -c - \
  || { rm -f "$CACHE_DIR/$CADDY_TGZ"; echo "ERROR: Caddy checksum mismatch; deleted cache" >&2; exit 1; }
tar -xzf "$CACHE_DIR/$CADDY_TGZ" -C "$CACHE_DIR" caddy
mv -f "$CACHE_DIR/caddy" webserver/bin/caddy
chmod +x webserver/bin/caddy

VERSION="$(awk '/^Version:/{print $NF}' webserver/apkg.rc)"
OUT="WDMyCloudEX2100_webserver_${VERSION}.bin"

docker run --rm --platform linux/amd64 -v "$(pwd)":/work -w /work/webserver \
  ubuntu:22.04 bash -c "
    apt-get update -qq >/dev/null 2>&1
    apt-get install -y -qq libxml2 openssl >/dev/null 2>&1
    mkdir -p /shim
    printf '%s\n' '#!/bin/sh' 'case \"\$1\" in' \
      '  bf-cbc|bf|enc) exec /usr/bin/openssl \"\$@\" -provider legacy -provider default ;;' \
      '  *) exec /usr/bin/openssl \"\$@\" ;;' 'esac' > /shim/openssl
    chmod +x /shim/openssl
    export PATH=/shim:\$PATH
    ../mksapkg-OS5 -E -s -m WDMyCloudEX2100 || true
"

# mksapkg names the output with a date stamp in parentheses; normalize it
BUILT="$(ls -t WDMyCloudEX2100_webserver_${VERSION}.bin* 2>/dev/null | head -1)"
[ -n "$BUILT" ] || { echo "ERROR: mksapkg produced no .bin" >&2; exit 1; }
mv -f "$BUILT" "$OUT"

# Sanity check: payload is a gzip tarball containing the app + metadata
tail -c +205 "$OUT" | tar tzf - >/dev/null 2>&1 || { echo "ERROR: $OUT payload is not a valid tar.gz" >&2; exit 1; }
shasum -a 256 "$OUT" > "$OUT.sha256"

echo "Built $OUT"
ls -la "$OUT" "$OUT.sha256"
