# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

NODEJS_MANAGER="pnpm"
inherit nodejs nodejs-mod systemd tmpfiles

DESCRIPTION="It bridges events and allows you to control your Zigbee devices via MQTT"
HOMEPAGE="https://www.zigbee2mqtt.io/"
COMMIT="1a55ed7330644bdafe129b6b0740fd8133720aef"

if [[ ${PV} == *9999* ]]; then
	EGIT_REPO_URI="https://github.com/Koenkk/zigbee2mqtt"
	EGIT_BRANCH="dev"
	inherit git-r3
else
	# The node_modules that upstream's pnpm lockfile resolves, named after
	# the lockfile: livecheck reuses it while the dependencies do not change.
	SRC_URI="https://github.com/Koenkk/${PN}/archive/${PV}.tar.gz -> ${P}.tar.gz
		https://www.inode64.com/dist/${PN}-63bab45c0c496951-node_modules.tar.xz"
fi

LICENSE="GPL-3"
# Dependent licenses
LICENSE+=" 0BSD BSD GPL-3+ ISC MIT PSF-2 Unlicense"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	acct-user/zigbee2mqtt
	app-misc/mosquitto
	net-libs/nodejs:=
"

src_unpack() {
	nodejs_unpack
}

src_prepare() {
	pushd node_modules/zigbee-herdsman >/dev/null || die
	eapply "${FILESDIR}/zigbee-herdsman-11.3.0-backup.patch"
	popd >/dev/null || die
	default
}

pkg_pretend() {
	if [[ -e "${EROOT}/etc/env.d/90${PN}" ]] && \
	    ! grep -q "CONFIG_PROTECT=\"/var/lib/${PN}\"" "${EROOT}/etc/env.d/90${PN}" 2>/dev/null; then
		eerror "Bad CONFIG_PROTECT"
		eerror "update ${EROOT}/etc/env.d/90${PN} to include CONFIG_PROTECT=\"/var/lib/${PN}\""
		eerror ""
		eerror ""
		die "Bad CONFIG_PROTECT"
	fi
}

src_install() {
	# Without a newline, as upstream writes it: the log and the frontend print
	# the hash inside parentheses.
	printf '%s' "${COMMIT}" > dist/.hash || die

	# Upstream only ships the example now, which also sets the MQTT server, the
	# frontend and the configuration version that a bare "advanced:" would lack.
	sed -e "/^advanced:/a\\    log_directory: /var/log/${PN}" \
		data/configuration.example.yaml > data/configuration.yaml || die

	nodejs-mod_src_install

	keepdir "/var/log/${PN}"

	insinto "/var/lib/${PN}"
	doins data/configuration.yaml

	dotmpfiles "${FILESDIR}/zigbee2mqtt.conf"

	doinitd "${FILESDIR}/${PN}"
	systemd_newunit "${FILESDIR}/${PN}-r1.service" "${PN}.service"

	newenvd - "90${PN}" <<-EOF
		CONFIG_PROTECT="/var/lib/${PN}"
	EOF

	# Hack to gzip frontend files to permit "Accept-Encoding: gzip": upstream only
	# ships brotli, which browsers do not request over plain HTTP.
	local frontend
	for frontend in zigbee2mqtt-frontend zigbee2mqtt-windfront; do
		gzip -k "${ED}$(nodejs_modules)/node_modules/${frontend}"/dist/{*.html,assets/*.js} || die
	done
}

pkg_preinst() {
	local modules=/usr/$(get_libdir)/node_modules/${PN}/node_modules
	local link name dir target

	# pnpm links each versioned package to its dependencies. When only the
	# package changes version, its old links point to directories that stay:
	# Portage then looks for other owners and warns that they may need
	# protection. They are private to this package, so drop them beforehand.
	if [[ -d ${EROOT}${modules} ]]; then
		while IFS= read -r -d '' name; do
			[[ -e ${ED}${modules}/${name} || -L ${ED}${modules}/${name} ]] && continue
			rm "${EROOT}${modules}/${name}" || die
		done < <(find "${EROOT}${modules}" -type l -printf '%P\0')
	fi

	# npm installed real directories where pnpm needs links. Remember only
	# the links blocked by those directories, including scoped packages.
	for link in "${ED}${modules}"/{*,@*/*}; do
		[[ -L ${link} ]] || continue
		name=${link#"${ED}${modules}/"}
		dir=${EROOT}${modules}/${name}
		[[ -d ${dir} && ! -L ${dir} ]] || continue
		# A broken -r2 upgrade already left these directories empty.
		rmdir --ignore-fail-on-non-empty "${dir}" || die
		[[ -d ${dir} ]] || continue
		target=$(readlink "${link}") || die
		printf '%s\t%s\n' "${name}" "${target}" >> "${T}/blocked-links" || die
	done
}

pkg_postinst() {
	# Portage saves the new links as .backup.NNNN before unmerging npm's
	# files. Replace only empty directories with the exact packaged links.
	if [[ -f ${T}/blocked-links ]]; then
		local modules=${EROOT}/usr/$(get_libdir)/node_modules/${PN}/node_modules
		local name target backup
		while IFS=$'\t' read -r name target; do
			[[ -L ${modules}/${name} ]] && continue
			for backup in "${modules}/${name}".backup.[0-9][0-9][0-9][0-9]; do
				[[ -L ${backup} && $(readlink "${backup}") == "${target}" ]] || continue
				[[ ! -e ${modules}/${name} ]] || rmdir "${modules}/${name}" || die
				mv -T "${backup}" "${modules}/${name}" || die
				break
			done
			[[ -L ${modules}/${name} ]] || die "Failed to migrate ${name} from npm to pnpm"
		done < "${T}/blocked-links"
	fi

	tmpfiles_process zigbee2mqtt.conf
	elog "For Home Assistant integration, install app-misc/homeassistant from the homeassistant overlay."
}
