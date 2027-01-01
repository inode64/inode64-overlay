# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module tmpfiles

DESCRIPTION="Service monitor that runs the checks of a service before restarting it"
HOMEPAGE="https://github.com/inode64/Sermo"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/Sermo.git"
else
	SRC_URI="
		https://github.com/inode64/Sermo/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-vendor.tar.xz
	"
	S="${WORKDIR}/Sermo-${PV}"
	KEYWORDS="~amd64 ~arm64"
fi

LICENSE="Apache-2.0"
# Dependent licenses
LICENSE+=" BSD BSD-2 ISC MIT MIT-0 MPL-2.0 public-domain"
SLOT="0"

BDEPEND=">=dev-lang/go-1.27.5"

DOCS=( CHANGELOG.md README.md README.es.md SECURITY.md docs )

src_unpack() {
	if [[ ${PV} == *9999 ]] ; then
		git-r3_src_unpack
		go-module_live_vendor
	else
		go-module_src_unpack
	fi
}

src_configure() {
	go-module_src_configure

	# Exported, because "make install" builds again. The Makefile strips the
	# binaries by default, and its sbindir depends on the host that builds.
	export GO_LDFLAGS="" sbindir="${EPREFIX}/usr/sbin"
	[[ ${PV} == *9999 ]] || export VERSION="v${PV}"
}

src_compile() {
	emake build
}

src_test() {
	# The path of a Unix socket cannot be longer than 107 bytes.
	local -x TMPDIR=/tmp
	ego test ./...
}

pkg_postinst() {
	tmpfiles_process sermo.conf

	if [[ -z ${REPLACING_VERSIONS} ]] ; then
		elog "sermod is not enabled. Choose the services to watch first, with"
		elog "\"sermoctl wizard service\", and check them with \"sermoctl config validate\"."
	fi
}
