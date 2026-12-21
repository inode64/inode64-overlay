# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit optfeature systemd

DESCRIPTION="A real-time web log analyzer and interactive viewer in a terminal"
HOMEPAGE="https://goaccess.io"
SRC_URI="https://tar.goaccess.io/${P}.tar.gz"

# The binary embeds the HTML report assets and bundled code: tpl (BSD-1),
# SHA-1, SipHash and pdjson (public domain, Unlicense), D3 (ISC), TopoJSON
# (BSD) and Hogan (Apache-2.0)
LICENSE="MIT Apache-2.0 BSD BSD-1 ISC public-domain Unlicense"
SLOT="0"
KEYWORDS="~amd64 ~x86"
IUSE="debug geoip geoipv2 getline ssl unicode zlib"
REQUIRED_USE="geoipv2? ( geoip )"

RDEPEND="
	acct-user/goaccess
	sys-libs/ncurses:=[unicode(+)?]
	geoip? (
		!geoipv2? ( dev-libs/geoip )
		geoipv2? ( dev-libs/libmaxminddb:= )
	)
	ssl? ( dev-libs/openssl:= )
	zlib? ( virtual/zlib:= )
"
DEPEND="${RDEPEND}"

PATCHES=(
	# goaccess aborts on exit when fifo-in or fifo-out are set
	"${FILESDIR}"/${PN}-1.13.1-fifo-free.patch
)

src_prepare() {
	default

	# Default to the combined format that Apache and nginx write, and point
	# the commented examples to the database directory and to where
	# net-misc/geoipupdate stores the GeoIP2 databases
	sed -i -e '/^#log-format COMBINED$/s/^#//' \
		-e '/^#db-path /s|/tmp$|/var/lib/goaccess/db|' \
		-e '/^#geoip-database /s|/usr/local/|/usr/|' \
		config/goaccess.conf || die

	local expr
	for expr in '^log-format COMBINED$' '^#db-path /var/lib/goaccess/db$' \
		'^#geoip-database /usr/share/GeoIP/'; do
		grep -q "${expr}" config/goaccess.conf || die "goaccess.conf lacks ${expr}"
	done
}

src_configure() {
	local myeconfargs=(
		$(use_enable debug)
		$(use_enable geoip geoip "$(usex geoipv2 mmdb legacy)")
		$(use_enable unicode utf8)
		$(use_with getline)
		$(use_with ssl openssl)
		$(use_with zlib)
	)
	econf "${myeconfargs[@]}"
}

src_install() {
	default

	newinitd "${FILESDIR}"/goaccess.initd goaccess
	newconfd "${FILESDIR}"/goaccess.confd goaccess
	systemd_dounit "${FILESDIR}"/goaccess.service
	systemd_newunit "${FILESDIR}"/goaccess-report_at.service goaccess-report@.service
	systemd_newunit "${FILESDIR}"/goaccess-report_at.timer goaccess-report@.timer

	diropts -o goaccess -g goaccess -m 0700
	keepdir /var/lib/goaccess/db /var/log/goaccess
}

pkg_postinst() {
	use geoipv2 && optfeature "GeoIP2 database updates" net-misc/geoipupdate

	local v
	for v in ${REPLACING_VERSIONS:-0}; do
		ver_test "${v}" -ge 1.13 && continue
		elog "The goaccess services run as the goaccess user, which needs read access"
		elog "to the web server logs set as log-file in /etc/goaccess/goaccess.conf."
		elog "goaccess-report@NAME.timer writes a static report every 15 minutes"
		elog "from /etc/goaccess/NAME.conf (log-file, log-format and output)."
		if [[ ${v} != 0 ]]; then
			ewarn "Since 1.13, GoAccess refuses --ws-auth secrets shorter than 32 bytes:"
			ewarn "replace them, e.g. with the output of 'openssl rand -hex 32'."
		fi
		break
	done
}
