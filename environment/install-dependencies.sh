#!/bin/sh
set -eu
if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: sudo sh environment/install-dependencies.sh" >&2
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
  build-essential gcc g++ make cmake pkg-config git curl ca-certificates \
  perl libperl-dev libmodern-perl-perl bison flex m4 ragel re2c ccache dos2unix texinfo texi2html \
  cpanminus libboost-all-dev zlib1g-dev libzstd-dev \
  unzip zip xz-utils tar gzip python3 \
  xvfb xauth \
  libsdl2-2.0-0 libsdl2-ttf-2.0-0 libglew2.2 libpng16-16 \
  libtheora0 libvorbis0a libogg0 libtcl8.6 libfreetype6 libfontconfig1
echo "System dependencies installed."
