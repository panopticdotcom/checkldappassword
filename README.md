checkldappassword
=================

checkldappassword checks a user's password against an LDAP directory
by binding to LDAP as that user.  It follows D. J. Bernstein's
checkpassword interface, so it works with programs written for
checkpassword, such as qmail-smtpd with an SMTP AUTH patch.

It needs no privileged LDAP account, never sees a password hash, runs
no daemon and is not setuid.  The LDAP server checks the password
itself.

    https://github.com/panopticdotcom/checkldappassword
    https://panopticdotcom.github.io/checkldappassword/


How it works
------------

The program that calls it (for example qmail-smtpd) runs

    checkldappassword prog [arg ...]

and writes `user\0password\0timestamp\0`, at most 512 bytes, to its
file descriptor 3 (https://cr.yp.to/checkpwd/interface.html).
checkldappassword puts the user name into `LDAP_USER_DN` and tries an
LDAP simple bind with that DN and the password.  If the server
accepts it, checkldappassword runs `prog`.  Otherwise it exits:

    1     the password was refused (wrong password, unknown user,
          empty password, unusable user name)
    2     misuse (no prog, or malformed input)
    111   a temporary failure: no server could be reached or
          answered, TLS failed, or the settings are wrong


Settings
--------

All settings come from the environment:

    LDAP_URI              ldaps://host[:port], ldap://host[:port] or
                          ldapi://socket  (required).  Up to 8,
                          separated by spaces, are tried in order
                          (see "Several servers" below)
    LDAP_USER_DN          the user's DN, with %u where the user name
                          goes, e.g. uid=%u,ou=People,dc=example,dc=com
                          (required)
    LDAP_CA_FILE          CA certificates to trust; default: the
                          system's trust store
    LDAP_TIMEOUT          seconds to wait for each server, 1 to 300;
                          default 10
    LDAP_INSECURE_NO_TLS  1 to use ldap:// without StartTLS, sending
                          the password in clear text

OpenLDAP's own `ldap.conf` files and `LDAP*` variables (such as
`LDAPTLS_REQCERT`) are ignored, so only the settings above apply.


Several servers
---------------

With a replica, list both, the one to prefer first:

    LDAP_URI=ldap://ldap1.example.com ldap://ldap2.example.com

The servers are tried in the order given, every time.  The next one
is tried only when a server gives no answer: it can't be reached,
doesn't answer within `LDAP_TIMEOUT`, TLS fails (including a
certificate that doesn't verify), or it reports itself down, busy or
unavailable.  Each such server is logged on stderr.  If none answers,
the exit status is 111.

An answer ends the check, whichever server gives it.  A refused
password is refused at once and never tried on another server, so a
password guess counts once, and a replica that is behind can't accept
a password the first server has refused.

A server that accepts connections but never answers costs
`LDAP_TIMEOUT` seconds before the next is tried, so with several
servers a shorter `LDAP_TIMEOUT`, such as 5, keeps a login from
waiting long.  One that refuses connections is skipped at once.

Each server's certificate must match the host name or address in its
own URI.  The whole list is checked before any server is tried, so a
mistake anywhere in it fails every login, not just some.


Using it with qmail-smtpd
-------------------------

With an SMTP AUTH patch, qmail-smtpd takes the checkpassword program
and the program it should run as arguments.  Keep the settings in an
envdir, for example `/var/qmail/control/ldap/`, with one file per
variable:

    /var/qmail/control/ldap/LDAP_URI:      ldaps://ldap.example.com
    /var/qmail/control/ldap/LDAP_USER_DN:  uid=%u,ou=People,dc=example,dc=com

and in qmail-smtpd's run script:

    exec envdir /var/qmail/control/ldap \
      tcpserver ... qmail-smtpd mail.example.com \
        /usr/bin/checkldappassword /bin/true

The settings hold no secrets: checkldappassword has no LDAP password
of its own.


How it guards the password
--------------------------

- An empty password is refused before contacting the server.  A DN
  with an empty password is an "unauthenticated" bind, which many
  LDAP servers accept as an anonymous login, so passing it on would
  let anyone in.
- Any user name SMTP AUTH can carry works: 1 to 256 bytes of valid
  UTF-8.  It goes into `LDAP_USER_DN` as an RFC 4514 attribute value
  with every byte that isn't a letter or digit written as `\XX`, so the
  server reads back exactly the name given and no name can change
  which entry is checked.
- `ldap://` always upgrades with StartTLS, and fails if the server
  can't, unless `LDAP_INSECURE_NO_TLS=1`.  Certificates and host names
  are always verified, with TLS 1.2 or later.
- It refuses to run setuid or setgid.  Its settings come from the
  environment, so a setuid copy could be pointed at a fake server.
- It doesn't switch to the user's uid, gid or home directory, as
  djb's checkpassword does.  It runs the next program as whoever ran
  it.  SMTP AUTH only needs the exit status.
- The password is wiped from memory before the next program runs, and
  on every exit.


Installing
----------

Each release has .rpm packages for AlmaLinux, Rocky Linux, Oracle
Linux and RHEL 9 and 10 and for Fedora, and .deb packages for Debian 12
and 13 and Ubuntu 24.04 and 26.04, for x86_64.  INSTALL.md says which
to pick, how to install it with one command, and how to check it
first.  On other systems, build it from source.


Building from source
--------------------

You need a C compiler, make, and OpenLDAP's client library and
headers (`openldap-devel` on Fedora, RHEL and its rebuilds;
`libldap-dev` on Debian and Ubuntu).

    make
    make install                   # /usr/local/bin/checkldappassword
    make install PREFIX=/usr       # /usr/bin/checkldappassword

`make install` honours `DESTDIR`.  The source is
`src/checkldappassword.c`.


Testing
-------

    sh tests/ci.sh el9

builds the package for one of the systems in `tools/targets` (with
`tools/package`, in a container of that system), installs it into a
clean container of the same system with its own package manager, and
runs `tests/ldap-test.sh` against the installed program: a
throwaway OpenLDAP server (Debian's slapd) with a test user, a test
CA and a server certificate, and some 55 checks covering the right
and wrong passwords, several servers (one down, one that never
answers, one whose TLS fails, a refusal that must not be retried),
empty passwords, unusable user names, a user
whose name has every DN-special character, a space, an @ and a
non-ASCII letter, TLS required and verified, unreachable servers, bad
settings, a setuid copy and misuse.  It needs openssl and Docker or
podman: `tools/engine` uses `docker` (which podman's Docker
compatibility also provides), or `podman` if there is no `docker`
command; `CONTAINER_ENGINE=podman` or `=docker` chooses.  CI runs it
on every system in `tools/targets` with Docker, and on one with podman
too; the release workflow runs it again on the packages it publishes.

    make check

builds and runs `tests/unit/names.c`, which checks the UTF-8
validation (including overlong forms, surrogates and cut-off
sequences) and the escaping directly.


Questions
---------

Why not let nslcd or sssd make LDAP users look local, and use djb's
checkpassword?

- sssd never hands out password hashes, so checkpassword can't check
  them.  nslcd can, but only by binding with an account that can read
  every user's password hash, which then has to live on the mail
  server.  Binding as the user needs neither.

Why does it refuse an empty password, when the server would say no?

- Many servers don't say no.  An LDAP bind with a DN and an empty
  password is an "unauthenticated" bind, which servers such as
  OpenLDAP (with `allow bind_anon_dn`) treat as a successful anonymous
  login.  The tests confirm the test server does exactly that.

Can it replace checkpassword for qmail-pop3d?

- No.  qmail-pop3d needs checkpassword to switch to the user's account
  and home directory, which needs root.  checkldappassword
  deliberately never runs as root.

Can users log in with their email address?

- Only if the directory entry has that exact value: with
  `LDAP_USER_DN=uid=%u,...`, a login as `user@example.com` checks the
  entry whose uid is `user@example.com`, not `user`.  It doesn't
  search the directory for the user, because that needs either an
  anonymous search or a search account.

Does it work with servers other than OpenLDAP?

- It should work with any LDAPv3 server that supports simple binds:
  OpenLDAP, 389 Directory Server, Active Directory and others.  The
  tests use OpenLDAP.


Releases
--------

Releases are numbered MAJOR.MINOR.PATCH and tagged with a signed tag,
which never moves.  A release pull request sets VERSION, regenerates
INSTALL.md (`tools/gen-install`) and adds the version line to CHANGES;
pushing the tag then runs `.github/workflows/release.yml`, which
checks the tag against VERSION and INSTALL.md, builds and tests every
package, and publishes them with a SHA256SUMS file and signed
build-provenance attestations.


License
-------

Dedicated to the public domain under CC0 1.0 Universal (`LICENSE`),
in the spirit of D. J. Bernstein's own checkpassword.  checkldappassword
was first written for panoptic qmail
(https://github.com/panopticdotcom/qmail).
