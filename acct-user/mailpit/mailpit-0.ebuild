# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit acct-user

DESCRIPTION="User for mail-mta/mailpit"
# Dynamic, as acct-user.eclass asks of overlays, so it cannot clash with ::gentoo.
ACCT_USER_ID=-1
ACCT_USER_GROUPS=( mailpit )
ACCT_USER_HOME=/var/lib/mailpit
ACCT_USER_HOME_PERMS=0750

acct-user_add_deps
