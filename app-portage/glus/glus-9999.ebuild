# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Gentoo Linux Utility Suite: the maintenance run and Portage tools"
HOMEPAGE="https://github.com/inode64/glus"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/glus.git"
else
	SRC_URI="https://github.com/inode64/glus/archive/${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64 ~x86"
fi

LICENSE="MIT"
SLOT="0"

RDEPEND="
	app-admin/perl-cleaner
	app-portage/gentoolkit
	app-portage/portage-utils
	virtual/mailx
	virtual/mta
"
BDEPEND=">=dev-lang/go-1.27.4"

src_unpack() {
	if [[ ${PV} == *9999 ]] ; then
		git-r3_src_unpack
		go-module_live_vendor
	else
		default
	fi
}

src_configure() {
	go-module_src_configure
}

src_compile() {
	local version=${PV}
	[[ ${PV} == *9999 ]] && version=${EGIT_VERSION:0:12}

	emake build VERSION="${version}"
}

src_test() {
	ego test ./...
}

src_install() {
	dosbin bin/glus
	# Called glus.sh, the name that schedules and hooks know the maintenance run by, glus runs "glus update".
	dosym glus /usr/sbin/glus.sh

	# glus update merges the updates of /etc/portage on its own: a glus.yml installed there would replace the
	# settings of the host at its next run. The defaults go here, for a host to copy.
	insinto /usr/share/${PN}
	doins conf/glus.yml conf/lostfiles.yml

	local DOCS=( README.md docs/*.md )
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
