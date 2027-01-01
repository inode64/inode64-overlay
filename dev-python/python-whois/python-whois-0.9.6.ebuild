# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Query and parse WHOIS domain registration data"
HOMEPAGE="
	https://github.com/richardpenman/whois/
	https://pypi.org/project/python-whois/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	dev-python/python-dateutil[${PYTHON_USEDEP}]
"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# queries WHOIS servers
	test/test_query.py
)

EPYTEST_DESELECT=(
	# reverse DNS lookups
	test/test_main.py::TestExtractDomain::test_ipv4
	test/test_main.py::TestExtractDomain::test_ipv6
)
