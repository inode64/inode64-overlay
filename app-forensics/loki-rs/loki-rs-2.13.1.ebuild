# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.91.0"

inherit cargo

DESCRIPTION="Multi-threaded YARA and IOC scanner, the Rust rewrite of Loki"
HOMEPAGE="https://github.com/Neo23x0/Loki-RS"
SRC_URI="
	https://github.com/Neo23x0/Loki-RS/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${P}-crates.tar.xz
"
S="${WORKDIR}/Loki-RS-${PV}"

LICENSE="GPL-3"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD BSD-2 BZIP2
	CDLA-Permissive-2.0 ISC MIT MPL-2.0 Unicode-3.0 ZLIB || ( CC0-1.0 MIT-0 )
"
SLOT="0"
# Only tested on amd64. cranelift, which yara-x uses, also supports arm64.
KEYWORDS="~amd64"

DEPEND="app-arch/zstd:="
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

PATCHES=(
	"${FILESDIR}"/${PN}-2.13.1-system-paths.patch
	"${FILESDIR}"/${PN}-2.13.1-no-self-upgrade.patch
)

DOCS=( README.md USAGE.md docs/score_calculation.md config/excludes.cfg.example )

src_configure() {
	# Link the system zstd instead of the copy bundled in zstd-sys. Exported for
	# all phases: cargo_src_test rebuilds and would pick the bundled copy.
	export ZSTD_SYS_USE_PKG_CONFIG=1
	cargo_src_configure
}

src_install() {
	# loki never scans the directory of its own executable: give it one of its
	# own, so that it does not skip /usr/bin.
	exeinto /usr/libexec/${PN}
	doexe "$(cargo_target_dir)"/{loki,loki-util}
	# /usr/bin/loki belongs to app-admin/loki (Grafana Loki).
	dosym -r /usr/libexec/${PN}/loki /usr/bin/loki-rs
	dosym -r /usr/libexec/${PN}/loki-util /usr/bin/loki-util

	insinto /etc/${PN}
	doins "${FILESDIR}"/excludes.cfg
	keepdir /var/lib/${PN}/signatures

	einstalldocs
}

pkg_postinst() {
	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "loki-rs scans with the rules in ${EROOT}/var/lib/${PN}/signatures."
		elog "Download the YARA-Forge Core set as root with 'loki-util update',"
		elog "and repeat it often: the rules go stale quickly."
	fi
}
