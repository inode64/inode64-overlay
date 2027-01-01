# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module systemd tmpfiles

DESCRIPTION="Self-hosted control plane for the Nebula mesh VPN"
HOMEPAGE="https://github.com/forgekeep/nebula-mesh"

SRC_URI="https://github.com/forgekeep/nebula-mesh/archive/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${P}-vendor.tar.xz
"

LICENSE="MIT"
# Dependent licenses
LICENSE+=" Apache-2.0 BSD ISC MPL-2.0 ZLIB public-domain"
SLOT="0"
KEYWORDS="~amd64 ~x86"
IUSE="+agent mgmt"
REQUIRED_USE="|| ( agent mgmt )"

DATA_DIR="/var/lib/nebula-mgmt"
DATABASE_FILE="${DATA_DIR}/nebula.db"
CONFIG_MGMT_FILE="/etc/nebula-mgmt/server.yml"
CONFIG_AGENT_FILE="/etc/nebula-agent/agent.yml"

RDEPEND="
	mgmt? (
		acct-user/nebula-mgmt
		dev-libs/openssl
	)
	agent? ( net-vpn/nebula )
"
# fowners in src_install needs them on the build host.
DEPEND="
	mgmt? (
		acct-user/nebula-mgmt
	)
"
BDEPEND=">=dev-lang/go-1.27.4"

DOCS=( README.md CHANGELOG.md )

PATCHES=(
	"${FILESDIR}"/${P}-relay-advertise-addrs.patch
)

src_prepare() {
	default

	# Nothing creates this file and the binary reads no variable from it unless
	# NEBULA_MGMT_MASTER_KEY is set there, so its absence must not stop the unit.
	# internal/releaseconfig tests require deploy/packaging to match
	# deploy/systemd except for ExecStart, so both copies get the same edit.
	sed -i -e 's|^EnvironmentFile=/etc|EnvironmentFile=-/etc|' \
		deploy/{systemd,packaging}/nebula-mgmt.service || die
}

src_compile() {
	# Upstream releases inject the version through goreleaser; without it
	# `nebula-agent version` and `nebula-mgmt version` report "dev".
	local ldflags="-X main.versionStr=${PV}"

	if use agent; then
		ego build -trimpath -ldflags "${ldflags}" -o nebula-agent ./cmd/nebula-agent
	fi
	if use mgmt; then
		ego build -trimpath -ldflags "${ldflags}" -o nebula-mgmt ./cmd/nebula-mgmt
	fi
}

src_test() {
	ego test ./...
}

src_install() {
	einstalldocs

	if use agent; then
		dobin nebula-agent

		insopts -m0600
		insinto /etc/nebula-agent
		doins configs/agent.example.yml
		fperms 0700 /etc/nebula-agent
		insopts -m0644

		newinitd "${FILESDIR}/nebula-agent.initd" nebula-agent
		newconfd "${FILESDIR}/nebula-agent.confd" nebula-agent
		systemd_dounit deploy/packaging/nebula-agent.service

		dotmpfiles "${FILESDIR}/nebula-agent.tmpfiles.conf"
	fi

	if use mgmt; then
		dobin nebula-mgmt

		insopts -m0600
		insinto /etc/nebula-mgmt
		doins configs/server.example.yml
		fperms 0700 /etc/nebula-mgmt
		fowners -R nebula-mgmt:nebula-mgmt /etc/nebula-mgmt
		insopts -m0644

		newinitd "${FILESDIR}/nebula-mgmt.initd" nebula-mgmt
		newconfd "${FILESDIR}/nebula-mgmt.confd" nebula-mgmt
		systemd_dounit deploy/packaging/nebula-mgmt.service

		dotmpfiles "${FILESDIR}/nebula-mgmt.tmpfiles.conf"
	fi
}

pkg_postinst() {
	if use agent; then
		elog "Copy /etc/nebula-agent/agent.example.yml to ${CONFIG_AGENT_FILE}"
		elog "and adjust it before starting the nebula-agent service."

		tmpfiles_process nebula-agent.tmpfiles.conf
	fi
	if use mgmt; then
		elog "Copy /etc/nebula-mgmt/server.example.yml to ${CONFIG_MGMT_FILE}"
		elog "and adjust it before starting the nebula-mgmt service."

		tmpfiles_process nebula-mgmt.tmpfiles.conf

		if [[ ! -e "${EROOT}${DATABASE_FILE}" ]]; then
			elog
			elog "Execute the following command to finish installation:"
			elog
			elog "# emerge --config \"=${CATEGORY}/${PF}\""
		fi
	fi
}

pkg_config() {
	if ! use mgmt; then
		einfo "Nothing to configure: the mgmt USE flag is disabled."
		return
	fi

	if [[ ! -e "${EROOT}${CONFIG_MGMT_FILE}" ]]; then
		einfo "Creating ${EROOT}${CONFIG_MGMT_FILE}"
		cat > "${EROOT}${CONFIG_MGMT_FILE}" <<-EOF || die
			listen: 127.0.0.1:8080
			data_dir: ${DATA_DIR}
			db_path: ${DATABASE_FILE}
			log_level: info
			master_key: "$(openssl rand -base64 32)"
		EOF
		chmod 0600 "${EROOT}${CONFIG_MGMT_FILE}" || die
		chown nebula-mgmt:nebula-mgmt "${EROOT}${CONFIG_MGMT_FILE}" || die
	fi

	einfo "Initializing database."
	"${EROOT}"/usr/bin/nebula-mgmt init --config "${EROOT}${CONFIG_MGMT_FILE}" || die
	chown nebula-mgmt:nebula-mgmt "${EROOT}${DATABASE_FILE}" || die
}
