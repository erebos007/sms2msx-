#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: sudo sh environment/install-openmsx-runtime-deps.sh" >&2
  exit 1
fi

. /etc/os-release
case "${ID:-}" in
  debian|ubuntu) ;;
  *) echo "Unsupported distribution: ${PRETTY_NAME:-unknown}. Debian/Ubuntu only." >&2; exit 1 ;;
esac

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  xvfb xauth \
  libsdl2-2.0-0 libsdl2-ttf-2.0-0 libglew2.2 libpng16-16 \
  libtheora0 libvorbis0a libogg0 libtcl8.6 libfreetype6 libfontconfig1 \
  libzstd1

echo "openMSX runtime dependencies installed."
