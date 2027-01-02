# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )
DISTUTILS_USE_PEP517=hatchling
inherit distutils-r1 pypi

DESCRIPTION="Library of web-related functions"
HOMEPAGE="
	https://scrapy.org/
	https://pypi.org/project/w3lib/
	https://github.com/scrapy/w3lib
"

LICENSE="BSD"
SLOT=0
KEYWORDS="~amd64 ~arm64"

RDEPEND=">=dev-python/frostwork-0.2.2[${PYTHON_USEDEP}]"

EPYTEST_PLUGINS=( hypothesis )
distutils_enable_tests pytest

distutils_enable_sphinx docs \
	dev-python/sphinx-notfound-page \
	dev-python/sphinx-rtd-theme

EPYTEST_DESELECT=(
	# https://github.com/scrapy/w3lib/issues/164
	tests/test_url.py::UrlTests::test_add_or_replace_parameter
)
