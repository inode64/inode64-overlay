# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 linux-info optfeature

DESCRIPTION="Identify malicious PyPI, npm, Go, crates.io and other packages"
HOMEPAGE="
	https://github.com/DataDog/guarddog/
	https://pypi.org/project/guarddog/
"
# The sdist has no tests.
SRC_URI="https://github.com/DataDog/guarddog/archive/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+sandbox"

# The upper limits of upstream are left out on purpose: that of pygit2 is for
# the libgit2 of Alpine, and those of tarsafe and disposable-email-domains only
# keep out fixes and new data. configparser and typing-extensions are backports
# that Python >= 3.11 does not use, and boto3 is only imported to read from S3.
RDEPEND="
	dev-python/click[${PYTHON_USEDEP}]
	dev-python/disposable-email-domains[${PYTHON_USEDEP}]
	dev-python/packaging[${PYTHON_USEDEP}]
	dev-python/prettytable[${PYTHON_USEDEP}]
	dev-python/pygit2[${PYTHON_USEDEP}]
	dev-python/python-whois[${PYTHON_USEDEP}]
	dev-python/pyyaml[${PYTHON_USEDEP}]
	dev-python/requests[${PYTHON_USEDEP}]
	dev-python/semantic-version[${PYTHON_USEDEP}]
	dev-python/tarsafe[${PYTHON_USEDEP}]
	dev-python/termcolor[${PYTHON_USEDEP}]
	dev-python/yara-python[${PYTHON_USEDEP}]
	sandbox? ( >=dev-python/nono-py-0.15.0[${PYTHON_USEDEP}] )
"
BDEPEND="
	test? ( dev-python/boto3[${PYTHON_USEDEP}] )
"

PATCHES=(
	"${FILESDIR}/${PN}-3.2.0-user-cache-dir.patch"
	"${FILESDIR}/${PN}-3.2.0-optional-sandbox.patch"
)

EPYTEST_PLUGINS=( pytest-mock )
distutils_enable_tests pytest

EPYTEST_IGNORE=(
	# needs sarif-tools, which is not packaged
	tests/reporters/test_sarif.py
)

EPYTEST_DESELECT=(
	# Python >= 3.14 already rejects these archives, with another message
	tests/core/test_archives.py::test_cd_size_zero
	# needs a git checkout
	tests/core/test_github_action_project_scanner.py::test_githubactions_find_requirements
	# need network
	tests/core/test_extension_scanner.py::test_download_and_get_package_info
	tests/core/test_github_action_scanner.py::test_download_and_get_github_action_by_
	tests/core/test_go_package_scanner.py::test_download_and_get_package_info
	tests/core/test_npm_package_scanner.py::test_download_and_get_package_info
	tests/core/test_npm_package_scanner.py::test_metadata_mismatch_on_scoped_npm_package
	tests/core/test_npm_requirements_scanner.py::test_npm_requirements_scanner
	tests/core/test_pypi_requirements_scanner.py::test_requirements_scanner
	tests/core/test_rubygems_package_scanner.py::test_download_and_get_package_info
	tests/core/test_rubygems_package_scanner.py::test_get_gem_info
)

pkg_setup() {
	use sandbox && CONFIG_CHECK="~SECURITY_LANDLOCK"
	linux-info_pkg_setup
}

pkg_postinst() {
	if use sandbox; then
		elog "guarddog refuses to scan if Landlock is not active. Besides building it,"
		elog "\"landlock\" must be in CONFIG_LSM or in the lsm= boot parameter."
		elog "Otherwise, --no-sandbox scans without isolation."
	else
		elog "Without USE=sandbox, every scan needs --no-sandbox."
	fi

	optfeature "scanning packages stored in S3" dev-python/boto3
}
