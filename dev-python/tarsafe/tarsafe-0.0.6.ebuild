# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Safe subclass of TarFile that refuses to extract outside the target"
HOMEPAGE="
	https://github.com/beatsbears/tarsafe/
	https://pypi.org/project/tarsafe/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_DESELECT=(
	# the sdist lacks test/data and upstream does not tag its releases
	test/test_tarsafe.py::test_bad_files
	test/test_tarsafe.py::test_good_file
	test/test_tarsafe.py::test_good_files
)

src_prepare() {
	# pyproject.toml names the removed poetry.masonry backend and version
	# 0.0.2: upstream builds its releases with setup.py.
	rm pyproject.toml || die
	# The directory is called test, so it would be installed.
	sed -i -e "s:'tests\*':'test*':" setup.py || die

	distutils-r1_src_prepare
}
