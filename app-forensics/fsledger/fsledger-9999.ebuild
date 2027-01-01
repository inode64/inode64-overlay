# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module systemd

DESCRIPTION="File integrity monitoring with Git history, alerts and reports"
HOMEPAGE="https://github.com/inode64/fsledger"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/fsledger.git"
else
	SRC_URI="
		https://github.com/inode64/fsledger/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-vendor.tar.xz
	"
	KEYWORDS="~amd64 ~arm64"
fi

LICENSE="GPL-3+"
# Dependent licenses
LICENSE+=" Apache-2.0 BSD BSD-2 CC0-1.0 MIT MIT-0"
SLOT="0"
IUSE="test"
RESTRICT="!test? ( test )"

RDEPEND="dev-vcs/git"
BDEPEND="
	>=dev-lang/go-1.27.5
	test? ( dev-vcs/git )
"

DOCS=( CHANGELOG.md README.md README.es.md SECURITY.md )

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

	# Exported, because "make install" builds again.
	if [[ ${PV} == *9999 ]] ; then
		export VERSION=${EGIT_VERSION:0:12}
	else
		export VERSION="v${PV}"
	fi
}

src_compile() {
	emake build
}

src_test() {
	# It looks for "/a" in paths that here hold "/app-forensics".
	ego test -skip '^TestInterleavedActorsProduceIsolatedCommits$' ./...
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" SYSCONFDIR="${EPREFIX}/etc" \
		SYSTEMDUNITDIR="$(systemd_get_systemunitdir)" \
		install install-openrc install-systemd
	einstalldocs
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]] ; then
		elog "fsledger is not enabled. Review ${EROOT}/etc/fsledger first: the example"
		elog "services/web-polling.yaml needs your mail settings. Edit it, or leave it out"
		elog "of paths.repositories, and then run \"fsledger check\"."
	fi
}
