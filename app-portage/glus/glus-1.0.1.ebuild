# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Unattended updates, diagnostics and Portage tools for Gentoo"
HOMEPAGE="https://github.com/inode64/glus"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/glus.git"
else
	SRC_URI="
		https://github.com/inode64/glus/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-vendor.tar.xz
	"
	KEYWORDS="~amd64 ~arm64"
fi

LICENSE="MIT"
# Dependent licenses
LICENSE+=" Apache-2.0 BSD MIT-0"
SLOT="0"

RDEPEND="
	sys-apps/portage
	virtual/mta
"
BDEPEND=">=dev-lang/go-1.27.5"

DOCS=( CHANGELOG.md README.md SECURITY.md docs )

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
}

src_compile() {
	local version=v${PV}
	[[ ${PV} == *9999 ]] && version=${EGIT_VERSION:0:12}

	emake build VERSION="${version}"
}

src_test() {
	# The tests of the lists expect their directory to fit on the screen.
	local -x TMPDIR=/tmp
	ego test ./...
}

src_install() {
	# glus update merges the updates of /etc/portage on its own: a glus.yml installed there would replace the
	# settings of the host at its next run. The defaults go here, for a host to copy.
	emake DESTDIR="${D}" prefix="${EPREFIX}/usr" confdir="${EPREFIX}/usr/share/${PN}" install install-mcp-policy
	insinto /usr/share/${PN}
	doins conf/glus-mcp.sudoers

	einstalldocs
}

pkg_postinst() {
	local file
	for file in glus.yml lostfiles.yml; do
		[[ -e ${EROOT}/etc/portage/${file} ]] && continue

		if [[ ${file} == glus.yml && -e ${EROOT}/etc/portage/glus.conf ]]; then
			ewarn "glus reads ${EROOT}/etc/portage/glus.conf, which is deprecated, until glus.yml"
			ewarn "replaces it: write its settings in ${EROOT}/etc/portage/glus.yml, as"
			ewarn "${EROOT}/usr/share/${PN}/glus.yml shows, and remove glus.conf."
		else
			elog "glus uses its defaults until ${EROOT}/etc/portage/${file} exists: copy"
			elog "${EROOT}/usr/share/${PN}/${file} there to change them."
		fi
	done
}
