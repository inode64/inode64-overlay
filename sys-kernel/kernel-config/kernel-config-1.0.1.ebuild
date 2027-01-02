# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit python-single-r1

DESCRIPTION="Trim and tune the .config of a Linux kernel and report what Kconfig refused"
HOMEPAGE="https://github.com/inode64/kernel-config"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/kernel-config.git"
else
	SRC_URI="https://github.com/inode64/kernel-config/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64"
fi

LICENSE="AGPL-3"
SLOT="0"
IUSE="test"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"
RESTRICT="!test? ( test )"

RDEPEND="${PYTHON_DEPS}"
BDEPEND="
	${PYTHON_DEPS}
	test? (
		$(python_gen_cond_dep '
			dev-python/pytest-xdist[${PYTHON_USEDEP}]
		')
	)
"

DOCS=( CHANGELOG.md README.md SECURITY.md examples )

EPYTEST_PLUGINS=()
EPYTEST_XDIST=1

# The default target of the Makefile runs the checks of the developers.
src_compile() { :; }

src_test() {
	# Portage sets it to amd64, which the script takes for a cross build.
	local -x ARCH=
	epytest
}

src_install() {
	# Not python_doscript: the profiles run the script of their parent
	# directory, and would look for it from the directory of python-exec.
	exeinto /usr/share/${PN}
	doexe kernel-config.py download-kconfig.py
	exeinto /usr/share/${PN}/profiles
	doexe profiles/*.py
	python_fix_shebang "${ED}/usr/share/${PN}"
	# app-admin/eselect already installs /usr/bin/kernel-config
	dosym ../share/${PN}/kernel-config.py /usr/bin/kernel-config.py

	einstalldocs
	docompress -x /usr/share/doc/${PF}/examples
}
