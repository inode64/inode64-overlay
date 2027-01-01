# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

MY_P="opentelemetry-python-${PV}"
DESCRIPTION="OpenTelemetry Protobuf encoding"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-exporter-otlp-proto-common/
	https://github.com/open-telemetry/opentelemetry-python/
"
SRC_URI="
	https://github.com/open-telemetry/opentelemetry-python/archive/refs/tags/v${PV}.tar.gz
		-> ${MY_P}.gh.tar.gz
"
S="${WORKDIR}/${MY_P}/exporter/${PN}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

# The encoders import opentelemetry.sdk, which upstream leaves to the
# exporters that use this package.
# 1.45 is the oldest release that was tested.
RDEPEND="
	>=dev-python/opentelemetry-proto-${PV}[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-sdk-1.45[${PYTHON_USEDEP}]
"
# opentelemetry-test-utils imports private modules of the SDK it is released with.
BDEPEND="
	test? (
		dev-python/asgiref[${PYTHON_USEDEP}]
		=dev-python/opentelemetry-sdk-$(ver_cut 1-2)*[${PYTHON_USEDEP}]
		dev-python/requests[${PYTHON_USEDEP}]
	)
"

PATCHES=(
	"${FILESDIR}"/${PN}-sdk-1.45.patch
)

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

python_test() {
	cp -a "${BUILD_DIR}"/{install,test} || die
	local -x PATH=${BUILD_DIR}/test/usr/bin:${PATH}

	pushd "${WORKDIR}/${MY_P}/tests/opentelemetry-test-utils" >/dev/null || die
	distutils_pep517_install "${BUILD_DIR}"/test
	popd >/dev/null || die

	epytest
}
