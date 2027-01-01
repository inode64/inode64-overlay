# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3 pam shell-completion systemd

DESCRIPTION="Monitoring and managing daemons or similar programs running on a Unix system"
HOMEPAGE="https://mmonit.com/monit/"
EGIT_REPO_URI="https://github.com/MMonit/monit.git"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS=""
IUSE="pam ssl"

RDEPEND="virtual/zlib:=
	virtual/libcrypt:=
	pam? ( sys-libs/pam )
	ssl? ( dev-libs/openssl:0= )
"
DEPEND="${RDEPEND}"
# autotools and perl (pod2man) are what ./bootstrap runs on the git tree
BDEPEND="
	app-alternatives/yacc
	app-alternatives/lex
	dev-build/libtool
	dev-lang/perl
"
PATCHES=( "${FILESDIR}/monit_404.patch" )

src_prepare() {
	default
	./bootstrap || die
	sed -i -e '/^INSTALL_PROG/s/-s//' Makefile.in || die
}

src_configure() {
	local myeconfargs=(
		$(use_with pam)
		$(use_with ssl)
		# Installed below: "make install" names it monit.bash
		--with-bashcompletiondir=no
	)
	econf "${myeconfargs[@]}"
}

src_install() {
	default

	insinto /etc/logrotate.d
	newins "${FILESDIR}"/monit.logrotate monit

	insinto /etc
	insopts -m0600
	doins monitrc
	insopts -m0644

	newinitd "${FILESDIR}"/monit.initd-5.0-r1 monit
	systemd_dounit system/startup/${PN}.service

	newbashcomp system/bash/monit.bash ${PN}

	use pam && newpamd "${FILESDIR}"/${PN}.pamd ${PN}
}

pkg_postinst() {
	elog "Sample configurations are available at:"
	elog "https://mmonit.com/monit/documentation/"
}
