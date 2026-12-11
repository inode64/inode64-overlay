# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-env go-module

DESCRIPTION="Vulnerability scanner for open source dependencies and SBOMs"
HOMEPAGE="
	https://google.github.io/osv-scanner/
	https://github.com/google/osv-scanner
"
# The vendor archive is named after a digest of vendor/: livecheck reuses it
# while the dependencies do not change.
SRC_URI="https://github.com/google/${PN}/archive/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${PN}-13bbdea4bf6b6d74-vendor.tar.xz"

LICENSE="Apache-2.0"
# Dependent licenses
LICENSE+=" BSD BSD-2 ISC MIT MIT-0 MPL-2.0 Unlicense"
SLOT="0"
KEYWORDS="~amd64"

BDEPEND=">=dev-lang/go-1.27.3"

src_unpack() {
	local archive
	local -a vendor=()

	for archive in ${A}; do
		if [[ ${archive} == *-vendor.tar.xz ]]; then
			vendor+=( "${archive}" )
		else
			unpack "${archive}"
		fi
	done

	# The archive holds vendor/ relative to go.mod. livecheck unpacks the
	# sources without it to build the archive of a new version.
	if (( ${#vendor[@]} )); then
		pushd "${S}" >/dev/null || die
		unpack "${vendor[@]}"
		popd >/dev/null || die
	fi

	# The rest of go-module_src_unpack, which would unpack the archive in
	# WORKDIR.
	go-env_set_compile_environment
}

src_compile() {
	# Without cgo, as upstream releases it.
	CGO_ENABLED=0 ego build -trimpath \
		-ldflags "-X github.com/google/${PN}/v2/internal/version.OSVVersion=${PV}" \
		-o ${PN} ./cmd/${PN}
}

src_test() {
	# These query api.osv.dev, PyPI or a Go module proxy.
	local -a online=(
		cmd/${PN}/fix
		cmd/${PN}/scan/source
		internal/scalibrenricher/govulncheck/source
		internal/scalibrextract/filesystem/vendored
		internal/sourceanalysis
	)
	local pkg list
	local -a pkgs=()

	list=$(ego list ./...) || die
	for pkg in ${list}; do
		has ${pkg#github.com/google/${PN}/v2/} "${online[@]}" || pkgs+=( "${pkg}" )
	done

	# As upstream's "make test": -short, and only the recorded HTTP replies.
	TEST_VCR_MODE=ReplayOnly ego test -short "${pkgs[@]}"
}

src_install() {
	dobin ${PN}
	einstalldocs
}
