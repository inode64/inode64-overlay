# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit nodejs nodejs-mod systemd tmpfiles

DESCRIPTION="A visual tool for wiring the Internet of Things"
HOMEPAGE="https://nodered.org"
SRC_URI="https://github.com/${PN}/${PN}/archive/refs/tags/${PV}.tar.gz  -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-node_modules.tar.xz"

LICENSE="Apache-2.0"
# Dependent licenses. OFL-1.1 is the Font Awesome font of the editor.
LICENSE+=" 0BSD Artistic-2 BSD BSD-2 BlueOak-1.0.0 CC-BY-3.0 CC0-1.0 ISC MIT OFL-1.1 PSF-2"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	acct-user/node-red
	>=net-libs/nodejs-22.9[npm]
"

NODEJS_EXTRA_FILES="packages"

# @node-rs/bcrypt (napi-rs, Rust) is only shipped as a prebuilt binary.
# https://github.com/inode64/inode64-overlay/issues/29
QA_PREBUILT="usr/lib*/node_modules/${PN}/node_modules/@node-rs/*/*.node"

src_install() {
	# Remove jsdoc-nr-template, prune use git to get the version
	rm -rf node_modules/jsdoc-nr-template/ || die
	sed -i -e '/jsdoc-nr-template/d' package.json || die

	nodejs-mod_src_install

	# The root package.json is the monorepo one, which declares no commands.
	local red="$(nodejs_modules)/packages/node_modules/${PN}/red.js"
	fperms +x "${red}"
	dosym -r "${red}" /usr/bin/${PN}

	dotmpfiles "${FILESDIR}"/node-red.conf

	doinitd "${FILESDIR}"/${PN}
	systemd_dounit "${FILESDIR}/${PN}.service"
}

pkg_postinst() {
	tmpfiles_process node-red.conf
}
