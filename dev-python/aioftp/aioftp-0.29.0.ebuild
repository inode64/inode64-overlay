# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="FTP client and server for asyncio"
HOMEPAGE="
	https://github.com/aio-libs/aioftp
	https://pypi.org/project/aioftp/
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

# The test suite needs siosocks, which is not packaged.
RESTRICT="test"
