# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module systemd

DESCRIPTION="One command and MCP server for the switches, UPS and other devices of a LAN"
HOMEPAGE="https://github.com/inode64/netbrida"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/netbrida.git"
else
	SRC_URI="
		https://github.com/inode64/netbrida/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-vendor.tar.xz
	"
	KEYWORDS="~amd64 ~arm64"
fi

LICENSE="GPL-3+"
# Dependent licenses
LICENSE+=" Apache-2.0 BSD ISC MIT MIT-0 MPL-2.0 public-domain"
SLOT="0"

BDEPEND=">=dev-lang/go-1.27.5"

DOCS=( CHANGELOG.md README.md README.es.md SECURITY.md examples/netbrida.yaml )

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
	ego test ./...
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	newinitd examples/netbrida-monitor.openrc netbrida-monitor
	systemd_dounit examples/netbrida-monitor.service
	einstalldocs
	docompress -x /usr/share/doc/${PF}/netbrida.yaml
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]] ; then
		elog "netbrida needs the devices in ${EROOT}/etc/netbrida/netbrida.yaml, which only"
		elog "its owner may read: see ${EROOT}/usr/share/doc/${PF}/netbrida.yaml"
	fi
}
