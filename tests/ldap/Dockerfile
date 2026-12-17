# A throwaway OpenLDAP server for tests/ldap-test.sh: Debian's
# slapd, with one test user.  Three instances: with TLS on 389
# (StartTLS) and 636 (ldaps), without TLS on 3389, and on 4389 one
# that tests/ldap-test.sh stops (SIGSTOP), so it accepts connections
# but never answers.  The script
# copies the test certificates in next to this file before building.
FROM docker.io/library/debian:trixie-20261123-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends slapd ldap-utils && \
    rm -rf /var/lib/apt/lists/*
COPY slapd-tls.conf slapd-notls.conf data.ldif entrypoint.sh ca.crt server.crt server.key /test/
RUN sed -i "s|@PASSWORD@|$(slappasswd -s 'correct horse battery staple')|" /test/data.ldif && \
    sed -e 's|slapd-notls|slapd-hang|' -e 's|ldap-notls|ldap-hang|' \
      /test/slapd-notls.conf > /test/slapd-hang.conf && \
    mkdir -p /var/lib/ldap-tls /var/lib/ldap-notls /var/lib/ldap-hang && \
    slapadd -f /test/slapd-tls.conf -l /test/data.ldif && \
    slapadd -f /test/slapd-notls.conf -l /test/data.ldif && \
    slapadd -f /test/slapd-hang.conf -l /test/data.ldif
CMD ["sh", "/test/entrypoint.sh"]
