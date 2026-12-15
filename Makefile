# checkldappassword
#
#   make                  build
#   make install          install as $(DESTDIR)$(BINDIR)/checkldappassword
#
# Needs a C compiler and OpenLDAP's client library and headers
# (openldap-devel or libldap-dev).

CFLAGS = -O2 -g -Wall -Wextra
PREFIX = /usr/local
BINDIR = $(PREFIX)/bin
LDLIBS = -lldap -llber

all: checkldappassword

checkldappassword: src/checkldappassword.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) -o $@ src/checkldappassword.c $(LDLIBS)

install: checkldappassword
	install -d $(DESTDIR)$(BINDIR)
	install -m 755 checkldappassword $(DESTDIR)$(BINDIR)/checkldappassword

clean:
	rm -f checkldappassword

.PHONY: all install clean
