#!/bin/sh
# Install what building checkldappassword needs, with the system's own
# package manager; with "package", also what building its package
# needs.  Runs inside a target's container.
set -e
if command -v dnf >/dev/null 2>&1; then
  dnf -y -q install gcc make openldap-devel ${1:+rpm-build redhat-rpm-config}
  dnf -q clean all
elif command -v apt-get >/dev/null 2>&1; then
  apt-get -q update
  DEBIAN_FRONTEND=noninteractive apt-get -y -q install --no-install-recommends \
    gcc make libc6-dev libldap-dev ${1:+dpkg-dev binutils}
  rm -rf /var/lib/apt/lists/*
else
  echo "tools/deps.sh: no dnf or apt-get" >&2; exit 1
fi
