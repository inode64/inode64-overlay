# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit nodejs-mod

DESCRIPTION="CLI to synchronize rules and configuration across AI coding tools"
HOMEPAGE="https://rulesync.dyoshikawa.com/
	https://github.com/dyoshikawa/rulesync"
SRC_URI="https://github.com/dyoshikawa/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${P}-node_modules.tar.xz"

LICENSE="Apache-2.0 BSD MIT PSF-2 PYTHON"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="
	dev-vcs/git
	>=net-libs/nodejs-22.22.2
"
BDEPEND=">=net-libs/nodejs-24.15.0[npm]"

src_unpack() {
	default

	# livecheck populates node_modules after unpacking the sources alone: make
	# it use the public registry. The build keeps .npmrc as released, since the
	# tests check its contents.
	if ! has "${P}-node_modules.tar.xz" ${A}; then
		sed -i '/^registry=/d' "${S}"/.npmrc || die
	fi
}

src_prepare() {
	nodejs-mod_src_prepare

	# Upstream runs its scripts with Bun, which is not in the Gentoo tree. The
	# only one that the build needs checks the types of the generated
	# declarations, and tsc does that as well.
	sed -i '/"build":/s/bun run check:dist-types/tsc -p tsconfig.dist.json/' \
		package.json || die

	# These integration tests execute Amp hooks and OpenCode plugins in Bun,
	# which is not needed to run rulesync.
	sed -i '/it("should preserve shell quoting and expansion when executed by Bun Shell"/s/it(/it.skip(/' \
		src/features/hooks/amp-hooks.test.ts || die
	sed -i '/generated plugin at runtime (real Bun)"/s/describe.concurrent(/describe.skip(/' \
		src/features/hooks/opencode-hooks-runtime.test.ts || die
}
