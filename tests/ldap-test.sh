#!/bin/sh
# Test checkldappassword against a throwaway OpenLDAP server
# (tests/ldap/).  Runs on the host, with an image that has
# checkldappassword as /usr/bin/checkldappassword (tests/ci.sh makes
# one):
#
#   sh tests/ldap-test.sh IMAGE
#
# It makes a test CA and a server certificate for localhost and
# 127.0.0.1, plus a second, unrelated CA; starts the server; and runs
# the checks, tests/ldap-cases.sh, as an unprivileged user (65534) in a
# container built from IMAGE that shares the server's network, so the
# server is at 127.0.0.1.
set -e
image=${1:?usage: tests/ldap-test.sh IMAGE}
dir=$(cd "$(dirname "$0")" && pwd)
engine=$(sh "$dir/../tools/engine")
tmp=$(mktemp -d)
srv=checkldappassword-ldap-$$
cleanup() {
  "$engine" rm -f "$srv" >/dev/null 2>&1 || true
  "$engine" rmi -f checkldappassword-ldap-server checkldappassword-test >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

cd "$tmp"
mkdir server client
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=test-ca \
  -keyout ca.key -out client/ca.crt 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj /CN=localhost \
  -keyout server/server.key -out server.csr 2>/dev/null
printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\n' > san.ext
openssl x509 -req -in server.csr -CA client/ca.crt -CAkey ca.key \
  -CAcreateserial -days 2 -extfile san.ext -out server/server.crt 2>/dev/null
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=other-ca \
  -keyout other.key -out client/other-ca.crt 2>/dev/null
cp client/ca.crt server/
chmod 644 server/server.key
cp "$dir"/ldap/* server/
cp "$dir/ldap-cases.sh" client/
cat > client/Dockerfile <<END
FROM $image
COPY ca.crt other-ca.crt ldap-cases.sh /test/
RUN cp /usr/bin/checkldappassword /test/checkldappassword-setuid && \\
    chmod 4755 /test/checkldappassword-setuid
END

"$engine" build -q -t checkldappassword-ldap-server server >/dev/null
"$engine" build -q -t checkldappassword-test client >/dev/null
"$engine" run -d --name "$srv" checkldappassword-ldap-server >/dev/null
i=0
until "$engine" exec "$srv" ldapwhoami -x -H ldap://127.0.0.1:3389 >/dev/null 2>&1 &&
      "$engine" exec "$srv" ldapwhoami -x -H ldap://127.0.0.1:4389 >/dev/null 2>&1 &&
      "$engine" exec "$srv" ldapwhoami -x -H ldap://127.0.0.1 >/dev/null 2>&1; do
  i=$((i + 1)); [ $i -lt 30 ] || { echo "FAIL: test LDAP server didn't start"; "$engine" logs "$srv"; exit 1; }
  sleep 1
done

# The server on 4389 stops answering: the kernel still accepts
# connections to it, but slapd never reads them.
"$engine" exec "$srv" sh -c 'kill -STOP $(cat /run/slapd-hang.pid)'

# The server really does accept a DN with an empty password (as
# anonymous): checkldappassword must refuse it itself.
who=$("$engine" exec "$srv" ldapwhoami -x -H ldap://127.0.0.1:3389 \
  -D uid=tester,ou=People,dc=example,dc=test -w '' 2>&1) || true
if [ "$who" = anonymous ]; then
  echo "  ok: the test server accepts an empty password as anonymous"
else
  echo "FAIL: the test server should accept an empty password: $who"; exit 1
fi

"$engine" run --rm --user 65534:65534 --network "container:$srv" \
  checkldappassword-test sh /test/ldap-cases.sh
