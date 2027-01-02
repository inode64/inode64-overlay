# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{11..14} )

inherit distutils-r1 git-r3

DESCRIPTION="Python package providing assets from js module for pygal"
HOMEPAGE="https://github.com/ionelmc/python-pygaljs"
EGIT_REPO_URI="https://github.com/ionelmc/python-pygaljs.git"

LICENSE="LGPL-3"
SLOT="0"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

src_unpack() {
	# The assets are a submodule with an SSH URL, which needs a GitHub key
	local -x GIT_CONFIG_COUNT=1
	local -x GIT_CONFIG_KEY_0="url.https://github.com/.insteadOf"
	local -x GIT_CONFIG_VALUE_0="git@github.com:"
	git-r3_src_unpack
}

src_prepare() {
	# setuptools refuses a symlink to a directory; the releases have a copy
	rm src/pygaljs/static/latest || die
	cp -r src/pygaljs/static/{2.0.x,latest} || die
	distutils-r1_src_prepare
}
