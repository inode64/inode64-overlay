# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="OpenTelemetry OTLP export utilities"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-exporter-otlp-common/
	https://github.com/open-telemetry/opentelemetry-python/
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"

# Upstream pins the same release of each package. 1.45 is the oldest one that was tested.
RDEPEND="
	>=dev-python/opentelemetry-exporter-http-transport-${PV}[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-sdk-1.45[${PYTHON_USEDEP}]
"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# needs dev-python/mocket, not packaged
	tests/test_http_client.py
)
