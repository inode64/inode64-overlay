# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.97.0"

inherit cargo shell-completion

DESCRIPTION="Static analysis tool for GitHub Actions"
HOMEPAGE="
	https://docs.zizmor.sh/
	https://github.com/zizmorcore/zizmor
"
SRC_URI="
	https://github.com/zizmorcore/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${P}-crates.tar.xz
"

LICENSE="MIT"
# Dependent crate licenses
LICENSE+="
	Apache-2.0 BSD BSD-2 Boost-1.0 CDLA-Permissive-2.0 ISC MIT MIT-0
	Unicode-3.0 ZLIB
"
SLOT="0"
KEYWORDS="~amd64"

DEPEND="dev-libs/jemalloc:="
RDEPEND="${DEPEND}"

QA_FLAGS_IGNORED="usr/bin/${PN}"

src_configure() {
	# Link the system jemalloc instead of the copy bundled in tikv-jemalloc-sys
	# (Gentoo bug #927338). Exported for all phases: src_test and
	# cargo_src_install rebuild and would otherwise pick the bundled copy.
	export CARGO_FEATURE_UNPREFIXED_MALLOC_ON_SUPPORTED_PLATFORMS=1
	export JEMALLOC_OVERRIDE="${ESYSROOT}/usr/$(get_libdir)/libjemalloc.so"
	cargo_src_configure
}

src_compile() {
	cargo_src_compile --package ${PN}

	local bin="$(cargo_target_dir)/${PN}" shell
	for shell in bash fish zsh; do
		"${bin}" --completions ${shell} > ${PN}.${shell} || die
	done
}

src_test() {
	local skip=(
		# The harness replaces the version with @@VERSION@@ before the
		# WORKSPACE_PATH filter, and the temporary directory under ${T}
		# contains ${PV}, so the snapshot no longer matches.
		config::test_config_ignores_workflow_named_zizmor
	)

	cargo_src_test --package ${PN} -- "${skip[@]/#/--skip=}"
}

src_install() {
	cargo_src_install --path crates/${PN}
	einstalldocs

	newbashcomp ${PN}.bash ${PN}
	newfishcomp ${PN}.fish ${PN}.fish
	newzshcomp ${PN}.zsh _${PN}
}
