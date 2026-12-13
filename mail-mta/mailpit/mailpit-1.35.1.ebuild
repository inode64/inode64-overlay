# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module nodejs-mod systemd

DESCRIPTION="Email and SMTP testing tool with API for developers"
HOMEPAGE="https://mailpit.axllent.org/ https://github.com/axllent/mailpit"
SRC_URI="https://github.com/axllent/${PN}/archive/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${P}-vendor.tar.xz
	https://www.inode64.com/dist/${P}-node_modules.tar.xz
"

LICENSE="MIT"
# Dependent licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MPL-2.0 public-domain"
SLOT="0"
# The node_modules tarball carries the esbuild binary for amd64.
KEYWORDS="~amd64"
IUSE="test"
RESTRICT="!test? ( test )"

RDEPEND="acct-user/mailpit"
BDEPEND=">=dev-lang/go-1.26.0"

src_compile() {
	# Builds server/ui/dist, which server/embed.go embeds in the binary.
	nodejs-mod_src_compile

	# The version of the upstream release, which the web UI compares with
	# the latest one on GitHub.
	ego build -trimpath -ldflags "-X github.com/axllent/${PN}/config.Version=v${PV}" -o ${PN} .
}

src_test() {
	ego test ./...
	nodejs-mod_src_test
}

src_install() {
	dobin ${PN}
	einstalldocs

	insinto /etc/${PN}
	newins "${FILESDIR}"/${PN}.conf ${PN}.conf

	newinitd "${FILESDIR}"/${PN}.initd ${PN}
	systemd_dounit "${FILESDIR}"/${PN}.service
	systemd_newunit "${FILESDIR}"/${PN}_at.service ${PN}@.service

	insinto /etc/logrotate.d
	newins "${FILESDIR}"/${PN}.logrotate ${PN}
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "Each instance reads /etc/${PN}/<name>.conf and stores its messages in"
		elog "/var/lib/${PN}/<name>.db. The default instance is named ${PN}. To add"
		elog "another one, copy ${PN}.conf to <name>.conf with ports of its own, then:"
		elog "  OpenRC:  ln -s ${PN} /etc/init.d/${PN}.<name>"
		elog "  systemd: systemctl enable --now ${PN}@<name>"
	fi
}
