# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Primary Rate ISDN (PRI) library"
HOMEPAGE="https://www.asterisk.org/ https://github.com/asterisk/libpri"
SRC_URI="https://downloads.asterisk.org/pub/telephony/${PN}/releases/${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

src_prepare() {
	default
	sed -i 's/ -Werror / /' Makefile || die
}

src_compile() {
	# An empty LIBPRI_OPT keeps the -O level of the user, and the default target
	# also builds the static library and test programs that are not installed.
	emake CC="$(tc-getCC)" LIBPRI_OPT= LDCONFIG=true libpri.so.1.4
}

src_install() {
	dolib.so libpri.so.1.4
	dosym libpri.so.1.4 /usr/$(get_libdir)/libpri.so
	doheader libpri.h
	dodoc ChangeLogs/ChangeLog-${PV}.md README TODO
}
