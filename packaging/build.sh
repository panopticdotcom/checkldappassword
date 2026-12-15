#!/bin/sh
# packaging/build.sh VERSION TARGET: build TARGET's package of VERSION
# into /out.  Runs inside TARGET's container (tools/package starts it)
# with the repository at /src, read-only.  The package build compiles
# with the system's own hardening flags plus -Wall -Wextra -Werror,
# and runs "make check".
set -e
version=$1 target=$2
sh /src/tools/deps.sh package >/dev/null
name=$(sh /src/tools/pkgname "$target" "$version")
w=$(mktemp -d)
d=$w/checkldappassword-$version
mkdir -p "$d/tests/unit"
mkdir -p "$d/src"
cp /src/src/checkldappassword.c "$d/src/"
cp /src/Makefile /src/LICENSE /src/README.md /src/CHANGES "$d/"
cp /src/tests/unit/*.c "$d/tests/unit/"

case $target in
el*|fc*)
  tar -C "$w" -czf "$w/checkldappassword-$version.tar.gz" "checkldappassword-$version"
  rpmbuild -bb --quiet --define "_topdir $w/rpm" --define "_sourcedir $w" \
    --define "dist .$target" --define "pkg_version $version" \
    /src/packaging/checkldappassword.spec
  cp "$w/rpm/RPMS/x86_64/$name" "/out/$name"
  ;;
deb*|ubuntu*)
  cd "$d"
  export DEB_BUILD_MAINT_OPTIONS=hardening=+all
  eval "$(dpkg-buildflags --export=sh)"
  make CFLAGS="$CFLAGS -Wall -Wextra -Werror" all check
  r=$d/debian/checkldappassword
  make install DESTDIR="$r" PREFIX=/usr
  strip --strip-unneeded --remove-section=.comment --remove-section=.note \
    "$r/usr/bin/checkldappassword"
  doc=$r/usr/share/doc/checkldappassword
  install -d "$doc"
  install -m 644 README.md CHANGES "$doc/"
  install -m 644 LICENSE "$doc/copyright"
  # dpkg-shlibdeps works out Depends from the binary, and wants a
  # debian/control to exist.
  printf 'Source: checkldappassword\n\nPackage: checkldappassword\nArchitecture: any\n' > debian/control
  depends=$(dpkg-shlibdeps -O -e debian/checkldappassword/usr/bin/checkldappassword |
    sed -n 's/^shlibs:Depends=//p')
  mkdir "$r/DEBIAN"
  cat > "$r/DEBIAN/control" <<END
Package: checkldappassword
Version: $version-1.$target
Architecture: $(dpkg --print-architecture)
Maintainer: Dossy Shiobara <dossy@panoptic.com>
Installed-Size: $(du -sk "$r/usr" | cut -f1)
Depends: $depends
Section: mail
Priority: optional
Homepage: https://github.com/panopticdotcom/checkldappassword
Description: check a password by binding to LDAP as the user
 checkldappassword checks a user's password against an LDAP directory
 by binding to LDAP as that user.  It follows D. J. Bernstein's
 checkpassword interface, so it works with programs written for
 checkpassword, such as qmail-smtpd with an SMTP AUTH patch.  It needs
 no privileged LDAP account, never sees a password hash, runs no daemon
 and is not setuid.
END
  dpkg-deb --root-owner-group --build "$r" "/out/$name" >/dev/null
  ;;
esac
# With rootful Docker this ran as root: give the package to whoever
# owns the output directory.
chown "$(stat -c %u:%g /out)" "/out/$name"
echo "built $name"
