# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit python-single-r1

DESCRIPTION="Annotate a web page in the browser and hand the changes to an AI assistant"
HOMEPAGE="https://github.com/inode64/ui-spec"

if [[ ${PV} == *9999 ]] ; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/inode64/ui-spec.git"
else
	SRC_URI="https://github.com/inode64/ui-spec/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64"
fi

LICENSE="MIT"
SLOT="0"
IUSE="test"
REQUIRED_USE="${PYTHON_REQUIRED_USE}"
RESTRICT="!test? ( test )"

RDEPEND="
	${PYTHON_DEPS}
	net-libs/nodejs
	$(python_gen_cond_dep '
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
"
BDEPEND="
	${PYTHON_DEPS}
	test? (
		$(python_gen_cond_dep '
			dev-python/jsonschema[${PYTHON_USEDEP}]
			dev-python/pyyaml[${PYTHON_USEDEP}]
		')
	)
"

DOCS=( CHANGELOG.md README.md docs )

src_compile() { :; }

src_test() {
	eunittest -s tests
}

src_install() {
	insinto /usr/share/${PN}
	doins -r demo package.json skills src

	# The command looks for python3 in PATH, which may not have PyYAML.
	newbin - ui-spec <<-EOF
		#!/bin/sh
		export UI_SPEC_PYTHON="\${UI_SPEC_PYTHON:-${PYTHON}}"
		exec node "${EPREFIX}/usr/share/${PN}/src/cli.js" "\$@"
	EOF

	einstalldocs
}
