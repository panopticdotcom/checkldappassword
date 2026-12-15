#!/bin/sh
# tests/ci.sh TARGET: build checkldappassword on TARGET (a name from
# tools/targets) and run the LDAP tests against that build.  Needs
# docker or podman (see tools/engine) and openssl.
set -e
cd "$(dirname "$0")/.."
target=$1
image=$(sh tools/image "$target")
"$(sh tools/engine)" build -q --build-arg BASE="$image" -f tests/Dockerfile.build \
  -t "checkldappassword-build:$target" . >/dev/null
echo "built on $target ($image)"
sh tests/ldap-test.sh "checkldappassword-build:$target"
