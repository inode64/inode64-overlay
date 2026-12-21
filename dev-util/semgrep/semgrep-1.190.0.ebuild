# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

# semgrep-core is written in OCaml and needs dozens of opam libraries that are
# not packaged, so it is taken prebuilt from the upstream wheel.
WHEEL_PYTAG="cp310.cp311.cp312.cp313.cp314.cp315.py310.py311.py312.py313.py314.py315"

DESCRIPTION="Lightweight static analysis for many languages"
HOMEPAGE="
	https://semgrep.dev/
	https://github.com/semgrep/semgrep/
	https://pypi.org/project/semgrep/
"
SRC_URI="
	$(pypi_sdist_url)
	amd64? (
		$(pypi_wheel_url --unpack "${PN}" "${PV}" "${WHEEL_PYTAG}" none-manylinux_2_34_x86_64)
	)
"

# MIT: tree-sitter runtime and grammars, libunwind
LICENSE="LGPL-2.1 MIT"
SLOT="0"
KEYWORDS="~amd64"
# auditwheel already rewrote semgrep-core: .dynstr spans two LOAD segments, and
# strip moves it out of both while DT_STRTAB keeps the old address.
RESTRICT="strip"

# semgrep.cli imports the MCP server, which needs the FastMCP API of mcp 1.x.
RDEPEND="
	app-arch/zstd
	dev-libs/elfutils
	dev-libs/gmp
	dev-libs/libev
	dev-libs/libpcre2
	net-misc/curl
	>=sys-libs/glibc-2.34
	dev-python/click-option-group[${PYTHON_USEDEP}]
	dev-python/glom[${PYTHON_USEDEP}]
	>=dev-python/mcp-1.29.0[${PYTHON_USEDEP}]
	<dev-python/mcp-2[${PYTHON_USEDEP}]
	dev-python/opentelemetry-exporter-otlp-proto-http[${PYTHON_USEDEP}]
	dev-python/opentelemetry-instrumentation-logging[${PYTHON_USEDEP}]
	dev-python/opentelemetry-instrumentation-requests[${PYTHON_USEDEP}]
	dev-python/opentelemetry-instrumentation-threading[${PYTHON_USEDEP}]
	dev-python/peewee[${PYTHON_USEDEP}]
	dev-python/rich[${PYTHON_USEDEP}]
	dev-python/ruamel-yaml[${PYTHON_USEDEP}]
	dev-python/semantic-version[${PYTHON_USEDEP}]
	dev-python/structlog[${PYTHON_USEDEP}]
	dev-python/tomli[${PYTHON_USEDEP}]
	dev-python/wcmatch[${PYTHON_USEDEP}]
"
BDEPEND="
	app-arch/unzip
"

QA_PREBUILT="usr/libexec/semgrep/*"

python_install() {
	distutils-r1_python_install

	# The CLI looks for semgrep-core in the semgrep.bin package before PATH.
	dosym -r /usr/libexec/semgrep/semgrep-core \
		"$(python_get_sitedir)/semgrep/bin/semgrep-core"
}

src_install() {
	distutils-r1_src_install

	# semgrep-core keeps the upstream RUNPATH ($ORIGIN/libs), since rewriting
	# it again breaks the binary as strip does (NixOS/patchelf#244).
	# Of the bundled libraries only two are installed: ::gentoo has no
	# libtree-sitter.so.0.26, and sys-libs/libunwind blocks
	# llvm-runtimes/libunwind.
	local bin="${WORKDIR}/${P}.data/purelib/semgrep/bin"
	exeinto /usr/libexec/semgrep
	doexe "${bin}"/semgrep-core
	insinto /usr/libexec/semgrep/libs
	doins "${bin}"/libs/{libtree-sitter,libunwind}.so.*
}

pkg_postinst() {
	elog "semgrep sends usage metrics to semgrep.dev when rules come from its"
	elog "registry. Use --metrics=off or SEMGREP_SEND_METRICS=off to disable them."
}
