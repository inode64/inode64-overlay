# Copyright 1999-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES="
	cfg-if@1.0.4
	chardetng@1.0.0
	displaydoc@0.2.7
	encoding_rs@0.8.35
	form_urlencoded@1.2.2
	heck@0.5.0
	html-escape@0.2.13
	icu_collections@2.4.0
	icu_locale_core@2.4.0
	icu_normalizer@2.4.0
	icu_normalizer_data@2.4.0
	icu_properties@2.4.0
	icu_properties_data@2.4.0
	icu_provider@2.4.0
	idna@1.1.0
	idna_adapter@1.2.2
	libc@0.2.186
	litemap@0.8.3
	memchr@2.8.2
	once_cell@1.21.4
	percent-encoding@2.3.2
	portable-atomic@1.13.1
	potential_utf@0.1.6
	proc-macro2@1.0.106
	pyo3-build-config@0.29.0
	pyo3-ffi@0.29.0
	pyo3-macros-backend@0.29.0
	pyo3-macros@0.29.0
	pyo3@0.29.0
	quote@1.0.46
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	simdutf8@0.1.5
	smallvec@1.16.3
	stable_deref_trait@1.2.1
	syn@2.0.118
	syn@3.0.9
	synstructure@0.14.0
	target-lexicon@0.13.5
	tinystr@0.8.5
	unicode-ident@1.0.24
	url@2.5.8
	utf8-width@0.1.8
	utf8_iter@1.0.4
	writeable@0.6.4
	yoke-derive@0.8.4
	yoke@0.8.4
	zerofrom-derive@0.1.8
	zerofrom@0.1.8
	zerotrie@0.2.5
	zerovec-derive@0.11.7
	zerovec@0.11.9
"

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=maturin
PYTHON_COMPAT=( python3_{12..14} )

RUST_MIN_VER="1.88.0"

inherit cargo distutils-r1 pypi

DESCRIPTION="One-pass HTML extraction with CSS and XPath selectors and no DOM"
HOMEPAGE="
	https://github.com/scrapy/frostwork
	https://pypi.org/project/frostwork/
"
SRC_URI+="
	${CARGO_CRATE_URIS}
"

LICENSE="Apache-2.0"
# Dependent crate licenses
LICENSE+=" Apache-2.0-with-LLVM-exceptions BSD MIT Unicode-3.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

RDEPEND=">=dev-python/typing-extensions-4.13[${PYTHON_USEDEP}]"

QA_FLAGS_IGNORED="usr/lib.*/py.*/site-packages/frostwork/_frostwork.*.so"

EPYTEST_PLUGINS=()
# The rest needs web-poet and the comparison tools of the repository.
EPYTEST_IGNORE=(
	tests/test_composition.py
	tests/test_doc_examples.py
	tests/test_docs_check.py
	tests/test_gates.py
	tests/test_make_gates.py
	tests/test_migration.py
	tests/test_python.py
	tests/test_release.py
	tests/test_typing.py
)
EPYTEST_DESELECT=(
	tests/test_audit_context.py::test_scan_covers_every_public_field_modifier
)
distutils_enable_tests pytest
