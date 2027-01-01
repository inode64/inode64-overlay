# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

# opentelemetry-exporter-otlp-common is released with this tag as 0.(N+21)bM
# for 1.N.M.
OTEL_CONTRIB_PV="0.$(( $(ver_cut 2) + 21 ))_beta$(ver_cut 3)"
MY_P="opentelemetry-python-${PV}"
DESCRIPTION="OpenTelemetry Collector Protobuf over HTTP Exporter"
HOMEPAGE="
	https://opentelemetry.io/
	https://pypi.org/project/opentelemetry-exporter-otlp-proto-http/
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

RDEPEND="
	>=dev-python/googleapis-common-protos-1.52[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-exporter-otlp-common-${OTEL_CONTRIB_PV}[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-exporter-otlp-proto-common-${PV}[${PYTHON_USEDEP}]
	>=dev-python/requests-2.7[${PYTHON_USEDEP}]
"

PATCHES=(
	"${FILESDIR}"/${PN}-sdk-1.45.patch
)

EPYTEST_PLUGINS=()
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# need dev-python/mocket, not packaged
	tests/metrics/test_otlp_metrics_exporter.py
	tests/test_proto_log_exporter.py
	tests/test_proto_span_exporter.py
)
