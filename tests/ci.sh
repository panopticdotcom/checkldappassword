#!/bin/sh
# tests/ci.sh TARGET [VERSION]: build TARGET's package (a name from
# tools/targets) into dist/, install it into a clean container of that
# system, and run the LDAP tests against the installed program.  The
# release workflow passes the release's VERSION; otherwise it is
# 0.0.0~ci.  Needs docker or podman (see tools/engine) and openssl.
set -e
cd "$(dirname "$0")/.."
target=$1 version=${2:-0.0.0~ci}
image=$(sh tools/image "$target")
sh tools/package "$target" "$version"
pkg=$(sh tools/pkgname "$target" "$version")
"$(sh tools/engine)" build -q --build-arg BASE="$image" --build-arg PKG="$pkg" \
  -f tests/Dockerfile.install -t "checkldappassword-installed:$target" dist >/dev/null
echo "installed $pkg on a clean $target ($image)"
sh tests/ldap-test.sh "checkldappassword-installed:$target"
