# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8
PHP_EXT_NAME="xdebug"
PHP_EXT_INI="yes"
PHP_EXT_ZENDEXT="yes"
PHP_EXT_INIFILE="3.0-xdebug.ini"

USE_PHP="php7-3 php7-4"

MY_PV="${PV/_/}"
MY_PV="${MY_PV/rc/RC}"

inherit flag-o-matic php-ext-source-r3

DESCRIPTION="A PHP debugging and profiling extension"
HOMEPAGE="https://xdebug.org/"
# Using tarball from GitHub for tests
SRC_URI="https://github.com/xdebug/xdebug/archive/${MY_PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${MY_PV}"
LICENSE="Xdebug"
SLOT="3"

KEYWORDS="~amd64 ~hppa ~ppc64 ~x86"
IUSE="test"

RESTRICT="!test? ( test )"

# config.m4 enables profiler compression whenever pkg-config finds zlib
DEPEND="virtual/zlib:="
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
	test? (
		php_targets_php7-3? ( dev-lang/php:7.3[cgi,phpdbg] )
		php_targets_php7-4? ( dev-lang/php:7.4[cgi,phpdbg] )
	)
"
DOCS=( README.rst CREDITS )
PHP_EXT_ECONF_ARGS=()

src_configure() {
	# Empty-parens prototypes take no arguments in C23, GCC 15's default
	append-cflags -std=gnu17
	# For PHP < 7.4 configure uses SED before looking for it, and then
	# silently drops the include paths of config.m4
	local -x SED="${BROOT}/bin/sed"
	php-ext-source-r3_src_configure
}

src_test() {
	local slot
	for slot in $(php_get_slots); do
		php_init_slot_env "${slot}"
		TEST_PHP_EXECUTABLE="${PHPCLI}" \
		TEST_PHP_CGI_EXECUTABLE="${PHPCGI}" \
		TEST_PHPDBG_EXECUTABLE="${PHPCLI}dbg" \
		TEST_PHP_ARGS="-n -d foo=yes -d session.save_path=/tmp -d zend_extension=${PHP_EXT_S}/modules/xdebug.so" \
		"${PHPCLI}" run-xdebug-tests.php -q -x -j4 --show-diff || die
	done
}

pkg_postinst() {
	ewarn "We have set xdebug.mode to off, as xdebug can be"
	ewarn "installed as a dependency, and not all users will want xdebug to be"
	ewarn "enabled by default. If you want to enable it, you should edit the"
	ewarn "ini file and set xdebug.mode to one or more modes e.g. develop,debug,trace"
}
