#!/bin/sh
# SUDO_ASKPASS for tools the playbook runs that call sudo themselves (paru):
# hands over the password install.sh asked for. never asked when sudo doesn't
# want a password
exec cat "${INSTALL_BECOME_PASS_FILE:?}"
