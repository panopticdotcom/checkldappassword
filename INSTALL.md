Installing checkldappassword
============================

This is for checkldappassword 1.0.1.  Its packages are attached to
its release:

    https://github.com/panopticdotcom/checkldappassword/releases/tag/1.0.1

and earlier releases are at

    https://github.com/panopticdotcom/checkldappassword/releases

Each package installs `/usr/bin/checkldappassword`, with README.md,
CHANGES and the license under `/usr/share/doc/checkldappassword/`.
Your package manager pulls in OpenLDAP's client library if it isn't
already installed.  The packages are for x86_64 (amd64).

(INSTALL.md is generated from INSTALL.md.in by tools/gen-install.)


Pick your system
----------------

- el9: AlmaLinux, Rocky Linux, Oracle Linux and RHEL 9

      sudo dnf install https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword-1.0.1-1.el9.x86_64.rpm

- el10: AlmaLinux, Rocky Linux, Oracle Linux and RHEL 10

      sudo dnf install https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword-1.0.1-1.el10.x86_64.rpm

- fc45: Fedora 45

      sudo dnf install https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword-1.0.1-1.fc45.x86_64.rpm

- deb12: Debian 12 (bookworm)

      curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword_1.0.1-1.deb12_amd64.deb
      sudo apt install ./checkldappassword_1.0.1-1.deb12_amd64.deb

- deb13: Debian 13 (trixie)

      curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword_1.0.1-1.deb13_amd64.deb
      sudo apt install ./checkldappassword_1.0.1-1.deb13_amd64.deb

- ubuntu24.04: Ubuntu 24.04 LTS

      curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword_1.0.1-1.ubuntu24.04_amd64.deb
      sudo apt install ./checkldappassword_1.0.1-1.ubuntu24.04_amd64.deb

- ubuntu26.04: Ubuntu 26.04 LTS

      curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword_1.0.1-1.ubuntu26.04_amd64.deb
      sudo apt install ./checkldappassword_1.0.1-1.ubuntu26.04_amd64.deb

For any other system, build it from source: see "Building from
source" in README.md.

Once it's installed, "Settings" and "Using it with qmail-smtpd" in
README.md say how to set it up.


Checking a package before installing it
---------------------------------------

Installing straight from a URL relies on HTTPS alone.  To check the
package first, download it with the release's checksums:

    curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/checkldappassword-1.0.1-1.el9.x86_64.rpm
    curl -LO https://github.com/panopticdotcom/checkldappassword/releases/download/1.0.1/SHA256SUMS
    sha256sum --ignore-missing -c SHA256SUMS

and, with the GitHub CLI, check that it was built by this repository's
release workflow from the tagged source:

    gh attestation verify checkldappassword-1.0.1-1.el9.x86_64.rpm -R panopticdotcom/checkldappassword

then install the file you checked:

    sudo dnf install ./checkldappassword-1.0.1-1.el9.x86_64.rpm

(These use the el9 package; put your system's in its place, and use
`sudo apt install ./FILE` on Debian and Ubuntu.)  The attestation is
signed through Sigstore and recorded in its public transparency log;
it names the workflow, the tag and the commit the package was built
from.


Updating and removing
---------------------

To update, install a newer release's package the same way.  To remove
it:

    sudo dnf remove checkldappassword      # el and fc packages
    sudo apt remove checkldappassword      # deb and ubuntu packages
