# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

MY_PV=${PV/_beta/b}
MY_P="opentelemetry-python-contrib-${MY_PV}"
# 0.NbM is released together with opentelemetry-python 1.(N-21).M.
OTEL_PV="1.$(( $(ver_cut 2) - 21 )).$(ver_cut 4)"
OTEL_P="opentelemetry-python-${OTEL_PV}"

DESCRIPTION="OpenTelemetry requests instrumentation"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-instrumentation-requests/
	https://github.com/open-telemetry/opentelemetry-python-contrib/
"
SRC_URI="
	https://github.com/open-telemetry/opentelemetry-python-contrib/archive/refs/tags/v${MY_PV}.tar.gz
		-> ${MY_P}.gh.tar.gz
	test? (
		https://github.com/open-telemetry/opentelemetry-python/archive/refs/tags/v${OTEL_PV}.tar.gz
			-> ${OTEL_P}.gh.tar.gz
	)
"
S="${WORKDIR}/${MY_P}/instrumentation/${PN}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

# requests is an extra upstream, but the instrumentor imports it.
RDEPEND="
	>=dev-python/opentelemetry-instrumentation-${PV}[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-util-http-${PV}[${PYTHON_USEDEP}]
	dev-python/requests[${PYTHON_USEDEP}]
"
# opentelemetry-test-utils imports private modules of the SDK it is released with.
BDEPEND="
	test? (
		dev-python/asgiref[${PYTHON_USEDEP}]
		=dev-python/opentelemetry-sdk-$(ver_cut 1-2 ${OTEL_PV})*[${PYTHON_USEDEP}]
	)
"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# needs dev-python/pytest-benchmark
	benchmarks
	# need dev-python/mocket, not packaged
	tests/test_requests_integration.py
	tests/test_user_agent_synthetic.py
)

python_test() {
	cp -a "${BUILD_DIR}"/{install,test} || die
	local -x PATH=${BUILD_DIR}/test/usr/bin:${PATH}

	pushd "${WORKDIR}/${OTEL_P}/tests/opentelemetry-test-utils" >/dev/null || die
	distutils_pep517_install "${BUILD_DIR}"/test
	popd >/dev/null || die

	epytest
}
