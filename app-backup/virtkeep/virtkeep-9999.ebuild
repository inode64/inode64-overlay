# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module optfeature shell-completion systemd

DESCRIPTION="Incremental backups of running libvirt virtual machines in Restic"
HOMEPAGE="https://github.com/inode64/virtkeep"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/virtkeep.git"
else
	SRC_URI="
		https://github.com/inode64/virtkeep/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${P}-vendor.tar.xz
	"
	KEYWORDS="~amd64"
fi

LICENSE="Apache-2.0"
# Dependent licenses
LICENSE+=" BSD BSD-2 ISC MIT MIT-0"
SLOT="0"
IUSE="apparmor"

RDEPEND="
	app-backup/restic
	sys-fs/fuse:3
"
BDEPEND=">=dev-lang/go-1.27.5"

DOCS=( CHANGELOG.md README.md README.es.md SECURITY.md docs/COMPATIBILITY.md docs/PERFORMANCE.md examples )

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
	# The path of a Unix socket cannot be longer than 107 bytes.
	local -x TMPDIR=/tmp
	ego test ./...
}

src_install() {
	dobin bin/virtkeep
	systemd_dounit packaging/systemd/*
	newbashcomp cmd/virtkeep/virtkeep.bash virtkeep

	if use apparmor ; then
		insinto /etc/apparmor.d/abstractions/libvirt-qemu.d
		doins packaging/apparmor/virtkeep
	fi

	einstalldocs
	docompress -x /usr/share/doc/${PF}/examples
}

pkg_postinst() {
	# A host that only keeps the repository or recovers files does not need it.
	optfeature "backing up and restoring the machines of this host" "app-emulation/libvirt[qemu]"
	optfeature "browsing a backup with restic mount" sys-fs/fuse:0
	optfeature "browsing the files of a backup" "app-emulation/libguestfs[fuse]"
}
