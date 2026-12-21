# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 optfeature

# Versioned like contrib, but released from the opentelemetry-python tag.
OTEL_PV=1.45.2
MY_P="opentelemetry-python-${OTEL_PV}"
DESCRIPTION="HTTP transport abstraction for the OpenTelemetry exporters"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-exporter-http-transport/
	https://github.com/open-telemetry/opentelemetry-python/
"
SRC_URI="
	https://github.com/open-telemetry/opentelemetry-python/archive/refs/tags/v${OTEL_PV}.tar.gz
		-> ${MY_P}.gh.tar.gz
"
S="${WORKDIR}/${MY_P}/exporter/${PN}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	~dev-python/opentelemetry-api-${OTEL_PV}[${PYTHON_USEDEP}]
"
BDEPEND="
	test? (
		dev-python/requests[${PYTHON_USEDEP}]
	)
"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# need dev-python/mocket, not packaged
	tests/test_requests_transport.py
	tests/test_urllib3_transport.py
)

pkg_postinst() {
	optfeature "the requests transport" dev-python/requests
	optfeature "the urllib3 transport" dev-python/urllib3
}
