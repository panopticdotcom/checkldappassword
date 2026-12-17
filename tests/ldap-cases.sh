#!/bin/sh
# The checks themselves.  tests/ldap-test.sh copies this into a test
# container and runs it there, as an unprivileged user, sharing the
# test LDAP server's network.
cl=/usr/bin/checkldappassword
good='correct horse battery staple'
fail=0
check() { if [ "$1" = "$2" ]; then echo "  ok: $3"; else echo "  WRONG: $3 (got $1, want $2)"; fail=1; fi; }
# try USER PASSWORD COMMAND...: feed USER\0PASSWORD\0timestamp\0 on fd 3
try() { u=$1; p=$2; shift 2; printf '%s\0%s\0%s\0' "$u" "$p" 0 | "$@" 3<&0 2>/dev/null; }
ran() { echo ran; }
# try2: the same, giving stderr instead
try2() { u=$1; p=$2; shift 2; printf '%s\0%s\0%s\0' "$u" "$p" 0 | "$@" 3<&0 2>&1 >/dev/null; }

export LDAP_USER_DN='uid=%u,ou=People,dc=example,dc=test'
export LDAP_CA_FILE=/test/ca.crt
export LDAP_TIMEOUT=5
# 127.0.0.1, not localhost: for "localhost" OpenLDAP checks the
# certificate against the machine's own host name instead.
S=ldaps://127.0.0.1

out=$(LDAP_URI=$S try tester "$good" $cl sh -c 'echo ran'); rc=$?
check $rc 0 "ldaps: the right password is accepted"
check "$out" ran "ldaps: the next program runs"
out=$(LDAP_URI=$S try tester 'wrong' $cl sh -c 'echo ran'); rc=$?
check $rc 1 "a wrong password is refused"
check "$out" "" "the next program doesn't run after a refusal"
LDAP_URI=$S try tester '' $cl true; check $? 1 "an empty password is refused"
LDAP_URI=$S try nosuchuser "$good" $cl true; check $? 1 "an unknown user is refused"
# Any UTF-8 user name is escaped into the DN, so none can change which
# entry is checked: these match no entry and are refused.
for u in 'tester,ou=People' 'tester,ou=People,dc=example,dc=test' '*' 'tester)' '-tester' 'test er' 'tester@example.test'; do
  LDAP_URI=$S try "$u" "$good" $cl true; check $? 1 "user name '$u' matches nothing and is refused"
done
LDAP_URI=$S try '' "$good" $cl true; check $? 1 "an empty user name is refused"
LDAP_URI=$S try "$(printf 'x%.0s' $(seq 257))" "$good" $cl true; check $? 1 "a 257-byte user name is refused"
LDAP_URI=$S try "$(printf 'tester\377')" "$good" $cl true; check $? 1 "a user name that isn't UTF-8 is refused"
LDAP_URI=$S try "$(printf 'te\300\257ster')" "$good" $cl true; check $? 1 "an overlong UTF-8 form is refused"
# A user whose name has every DN-special character, a space, an @ and
# a non-ASCII letter logs in: the escaping round-trips.
special=$(printf '#a, b+c="d"\\e<f>;g=h i@example.test j\303\274rgen')
LDAP_URI=$S try "$special" "$good" $cl true; check $? 0 "a user name full of special characters logs in"
LDAP_URI=$S try "$special" wrong $cl true; check $? 1 "... and a wrong password for it is refused"

LDAP_URI=ldap://127.0.0.1 try tester "$good" $cl true; check $? 0 "ldap:// with StartTLS works"
LDAP_URI=ldap://127.0.0.1:3389 try tester "$good" $cl true; check $? 111 "ldap:// to a server without TLS fails (temporary)"
LDAP_INSECURE_NO_TLS=1 LDAP_URI=ldap://127.0.0.1:3389 try tester "$good" $cl true; check $? 0 "LDAP_INSECURE_NO_TLS=1 allows ldap:// without TLS"
LDAP_INSECURE_NO_TLS=1 LDAP_URI=ldap://127.0.0.1:3389 try tester wrong $cl true; check $? 1 "... and still refuses a wrong password"
LDAP_INSECURE_NO_TLS=yes LDAP_URI=ldap://127.0.0.1:3389 try tester "$good" $cl true; check $? 111 "only LDAP_INSECURE_NO_TLS=1 turns TLS off"

LDAP_CA_FILE=/test/other-ca.crt LDAP_URI=$S try tester "$good" $cl true; check $? 111 "an untrusted certificate fails"
LDAP_CA_FILE=/test/other-ca.crt LDAP_URI=ldap://127.0.0.1 try tester "$good" $cl true; check $? 111 "an untrusted certificate fails with StartTLS too"
LDAP_URI=ldaps://127.0.0.2 try tester "$good" $cl true; check $? 111 "a certificate for another host name fails"
LDAPTLS_REQCERT=never LDAP_CA_FILE=/test/other-ca.crt LDAP_URI=$S try tester "$good" $cl true; check $? 111 "OpenLDAP's LDAPTLS_REQCERT=never is ignored"
LDAP_URI=ldaps://127.0.0.1:9 try tester "$good" $cl true; check $? 111 "an unreachable server is a temporary failure"

try tester "$good" env -u LDAP_URI $cl true; check $? 111 "LDAP_URI unset fails"
LDAP_URI=http://127.0.0.1 try tester "$good" $cl true; check $? 111 "a non-LDAP URI fails"

# Several servers, tried in order.  D is down (nothing listens), H
# accepts connections but never answers.
D=ldaps://127.0.0.1:9 H=ldap://127.0.0.1:4389
LDAP_URI="$D $S" try tester "$good" $cl true; check $? 0 "the first server down: the second accepts the password"
LDAP_URI="$D $S" try tester wrong $cl true; check $? 1 "the first server down: the second refuses a wrong password"
LDAP_URI="$S $D" try tester wrong $cl true; check $? 1 "a refusal from the first server is final: the second is never asked"
LDAP_URI="$S $D" try tester "$good" $cl true; check $? 0 "the first server answers: the second is never asked"
err=$(LDAP_URI="$D $S" try2 tester "$good" $cl true)
case $err in *"ldaps://127.0.0.1:9: "*) r=0;; *) r=1;; esac
check $r 0 "a server that gives no answer is logged"
start=$(date +%s)
LDAP_TIMEOUT=2 LDAP_URI="$H $S" try tester "$good" $cl true; rc=$?
took=$(( $(date +%s) - start ))
check $rc 0 "the first server hangs: the second answers after LDAP_TIMEOUT"
[ $took -ge 2 ] && [ $took -le 6 ] && r=0 || r=1
check $r 0 "... waiting about LDAP_TIMEOUT for the first ($took s)"
LDAP_URI="ldap://127.0.0.1:3389 $S" try tester "$good" $cl true; check $? 0 "StartTLS fails on the first server: the second accepts"
LDAP_URI="ldaps://127.0.0.2 $S" try tester "$good" $cl true; check $? 0 "a wrong certificate on the first server: the second accepts"
LDAP_URI="$D ldaps://127.0.0.1:10" try tester "$good" $cl true; check $? 111 "no server answers: a temporary failure"
LDAP_URI="	$D   $S " try tester "$good" $cl true; check $? 0 "spaces and tabs separate servers"
LDAP_URI="$D,$S" try tester "$good" $cl true; check $? 111 "a comma between servers is a settings error"
LDAP_URI="$S http://127.0.0.1" try tester "$good" $cl true; check $? 111 "a bad URI anywhere in the list fails before any server is tried"
LDAP_URI="$D $D $D $D $D $D $D $S" try tester "$good" $cl true; check $? 0 "8 servers are accepted"
LDAP_URI="$D $D $D $D $D $D $D $D $S" try tester "$good" $cl true; check $? 111 "more than 8 servers fails"
LDAP_URI="   " try tester "$good" $cl true; check $? 111 "an LDAP_URI of only spaces fails"
for t in 'uid=tester,ou=People,dc=example,dc=test' 'uid=%u,cn=%u' 'uid=%s'; do
  LDAP_USER_DN=$t LDAP_URI=$S try tester "$good" $cl true; check $? 111 "LDAP_USER_DN '$t' fails"
done
LDAP_TIMEOUT=0 LDAP_URI=$S try tester "$good" $cl true; check $? 111 "LDAP_TIMEOUT=0 fails"

LDAP_URI=$S try tester "$good" /test/checkldappassword-setuid true; check $? 111 "a setuid copy refuses to run"
LDAP_URI=$S try tester "$good" $cl; check $? 2 "no next program is misuse"
printf 'tester\0' | LDAP_URI=$S $cl true 3<&0 2>/dev/null; check $? 2 "input without a password is misuse"

[ $fail = 0 ] && echo "PASS: checkldappassword" || { echo "FAIL: checkldappassword"; exit 1; }
