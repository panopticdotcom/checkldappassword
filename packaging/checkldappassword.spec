# Built by packaging/build.sh, which defines pkg_version and dist.
%global debug_package %{nil}

Name:           checkldappassword
Version:        %{pkg_version}
Release:        1%{?dist}
Summary:        Check a password by binding to LDAP as the user
License:        CC0-1.0
URL:            https://github.com/panopticdotcom/checkldappassword
Source0:        checkldappassword-%{version}.tar.gz
BuildRequires:  gcc make openldap-devel

%description
checkldappassword checks a user's password against an LDAP directory
by binding to LDAP as that user.  It follows D. J. Bernstein's
checkpassword interface, so it works with programs written for
checkpassword, such as qmail-smtpd with an SMTP AUTH patch.  It needs
no privileged LDAP account, never sees a password hash, runs no daemon
and is not setuid.

%prep
%setup -q

%build
%make_build CFLAGS="%{optflags} -Wall -Wextra -Werror" LDFLAGS="%{build_ldflags}"

%check
make check CFLAGS="%{optflags} -Wall -Wextra -Werror" LDFLAGS="%{build_ldflags}"

%install
%make_install PREFIX=%{_prefix}
%{__strip} %{buildroot}%{_bindir}/checkldappassword

%files
%license LICENSE
%doc README.md CHANGES
%{_bindir}/checkldappassword
