#!/bin/sh
# tests/ci.sh TARGET: build checkldappassword on TARGET (a name from
# tools/targets) and run the LDAP tests against that build.  Needs
# podman and openssl.
set -e
cd "$(dirname "$0")/.."
target=$1
image=$(sh tools/image "$target")
podman build -q --build-arg BASE="$image" -f tests/Containerfile.build \
  -t "checkldappassword-build:$target" . >/dev/null
echo "built on $target ($image)"
sh tests/checkldappassword.sh "checkldappassword-build:$target"
