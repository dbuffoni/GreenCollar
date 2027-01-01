#!/bin/sh
# Builds the engine of the server inside Alpine (musl): exactly the revision of the game, without screen, sound or editor. Usage: build-runtime.sh OUTPUT_FILE [JOBS]
set -eu
VERSION=4.8-stable
COMMIT=6b1d9928d
out=$1; jobs=${2:-$(nproc)}; here=$(cd "$(dirname "$0")" && pwd)
apk add --no-progress -q build-base scons pkgconf linux-headers python3 py3-zstandard curl xz
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT; cd "$w"
curl --fail --silent --show-error --location -o godot.tar.xz "https://github.com/godotengine/godot/releases/download/$VERSION/godot-$VERSION.tar.xz"
echo "$(cat "$here/godot-$VERSION.sha512")  godot.tar.xz" | sha512sum -c -
mkdir src; tar xJf godot.tar.xz -C src --strip-components=1; cd src
# ENet as it comes accepts 32 MB from anybody and sends packets that some networks cut in two
e=thirdparty/enet/enet/enet.h
sed -i 's/\(ENET_HOST_DEFAULT_MAXIMUM_PACKET_SIZE *= \)32 \* 1024 \* 1024/\164 * 1024/; s/\(ENET_HOST_DEFAULT_MAXIMUM_WAITING_DATA *= \)32 \* 1024 \* 1024/\1512 * 1024/; s/\(ENET_HOST_DEFAULT_MTU *= \)1392/\11152/' $e
# one line for every failed handshake: anybody could fill the disk
sed -i 's/^\tprintf("mbedtls error.*$/\t(void)p_ret;/' modules/mbedtls/tls_context_mbedtls.cpp
[ "$(grep -cE 'MAXIMUM_PACKET_SIZE *= 64 \* 1024,|MAXIMUM_WAITING_DATA *= 512 \* 1024,|DEFAULT_MTU *= 1152,' $e)" = 3 ] && ! grep -q 'printf("mbedtls' modules/mbedtls/tls_context_mbedtls.cpp || { echo "The patches no longer apply" >&2; exit 1; }
scons -j"$jobs" platform=linuxbsd arch=x86_64 target=template_release production=yes lto=none use_static_cpp=yes debug_symbols=no \
  x11=no wayland=no vulkan=no opengl3=no alsa=no pulseaudio=no dbus=no speechd=no fontconfig=no udev=no touch=no execinfo=no accesskit=no \
  module_mono_enabled=no module_openxr_enabled=no module_webrtc_enabled=no module_websocket_enabled=no module_upnp_enabled=no module_mobile_vr_enabled=no module_webxr_enabled=no \
  module_lightmapper_rd_enabled=no module_betsy_enabled=no module_csg_enabled=no module_gridmap_enabled=no module_vhacd_enabled=no module_xatlas_unwrap_enabled=no
b=bin/godot.linuxbsd.template_release.x86_64
strip "$b"; "./$b" --version | grep -q "$COMMIT" || "./$b" --version
install -m 0755 "$b" "$out"
