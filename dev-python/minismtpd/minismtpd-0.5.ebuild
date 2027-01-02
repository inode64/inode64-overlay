# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="A minimal SMTP server"
HOMEPAGE="
	https://github.com/cuu508/minismtpd
	https://pypi.org/project/minismtpd/
"
# No sdist on PyPI
SRC_URI="https://github.com/cuu508/minismtpd/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD PSF-2"
SLOT="0"
KEYWORDS="~amd64"

distutils_enable_tests unittest
