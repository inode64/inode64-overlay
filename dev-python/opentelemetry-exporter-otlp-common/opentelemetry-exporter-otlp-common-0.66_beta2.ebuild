# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

# Versioned like contrib, but released from the opentelemetry-python tag.
OTEL_PV=1.45.2
MY_P="opentelemetry-python-${OTEL_PV}"
DESCRIPTION="OpenTelemetry OTLP export utilities"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-exporter-otlp-common/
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
	~dev-python/opentelemetry-exporter-http-transport-${PV}[${PYTHON_USEDEP}]
	~dev-python/opentelemetry-sdk-${OTEL_PV}[${PYTHON_USEDEP}]
"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# needs dev-python/mocket, not packaged
	tests/test_http_client.py
)
