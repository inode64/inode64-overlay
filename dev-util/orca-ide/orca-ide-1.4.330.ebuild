# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

NODEJS_MANAGER="pnpm"
inherit desktop multiprocessing nodejs optfeature systemd toolchain-funcs xdg

# The Electron major that package.json pins; src_prepare checks it.
ELECTRON_SLOT="45"
ORCA_TARGET="linux-x64-glibc"

DESCRIPTION="IDE to run coding agents in parallel, each in its own git worktree"
HOMEPAGE="
	https://www.onorca.dev/
	https://github.com/stablyai/orca
"
# The node_modules of the main and of the mobile pnpm workspaces, named after
# their lockfiles: livecheck reuses it while the dependencies do not change.
SRC_URI="
	https://github.com/stablyai/orca/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://www.inode64.com/dist/${PN}-7a6e49ca5d106150-node_modules.tar.xz
"
S="${WORKDIR}/orca-${PV}"

LICENSE="MIT"
# Dependent licenses of what the app, orcad and the mobile web client ship;
# all-rights-reserved is the Claude Agent SDK.
LICENSE+=" 0BSD Apache-2.0 BlueOak-1.0.0 BSD BSD-2 ISC PSF-2 Unlicense all-rights-reserved"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+gui server wayland"
REQUIRED_USE="
	|| ( gui server )
	wayland? ( gui )
"
# Vitest and Playwright suites that drive a running Electron app.
RESTRICT="bindist mirror test"

# node runs orcad, the CLI and the terminal daemon of the desktop app. The
# native addons target N-API 8, so they do not depend on the Node ABI.
RDEPEND="
	>=net-libs/nodejs-24:*
	dev-vcs/git
	sys-apps/ripgrep
	gui? ( dev-util/electron-bin:${ELECTRON_SLOT} )
	wayland? ( dev-libs/wayland )
"
DEPEND="wayland? ( dev-libs/wayland )"
BDEPEND="
	>=net-libs/nodejs-24:*
	dev-vcs/git
	gui? ( dev-util/electron-bin:${ELECTRON_SLOT} )
"

# Prebuilt by upstream and shipped through npm: the agent-browser driver, the
# file watcher, the koffi FFI addons and the speech-to-text libraries.
QA_PREBUILT="
	usr/lib*/${PN}/resources/agent-browser-*
	usr/lib*/${PN}/*/watcher.node
	usr/lib*/${PN}/resources/node_modules/@koromix/*
	usr/lib*/${PN}/resources/node_modules/@transcribe-cpp/*
"

src_unpack() {
	nodejs_unpack
}

# @USAGE: <file> <function> <statement>...
# Insert the statements at the start of a top-level function of upstream. Unlike a patch
# hunk, this does not depend on the code around it, which upstream rewrites in almost every
# release: it fails only when the function is gone.
orca_guard() {
	local file=$1 function=$2
	shift 2
	ORCA_STATEMENTS=$(printf '%s\n' "$@") awk -v name="${function}" '
		$0 ~ "^(export )?(async )?function " name "\\(" { found = 1 }
		{ print }
		# The line that closes the parameters, maybe with a TypeScript return type.
		found == 1 && /\)[^()]*\{$/ {
			n = split(ENVIRON["ORCA_STATEMENTS"], statements, "\n")
			for (i = 1; i <= n; i++) print "  " statements[i]
			found = 2
		}
		END { exit found != 2 }
	' "${file}" > "${T}"/orca-guard || die "No function ${function} in ${file}"
	mv "${T}"/orca-guard "${file}" || die
}

src_prepare() {
	local PATCHES=(
		"${FILESDIR}"/${PN}-1.4.285-build-commit.patch
		"${FILESDIR}"/${PN}-1.4.289-no-auto-update.patch
	)

	default

	cp "${FILESDIR}"/${PN}-electron-builder.cjs config/electron-builder.gentoo.cjs || die

	# Release gates of upstream that do not apply to a native build. The glibc floor is that
	# of the AppImage, whereas everything here links to the host glibc.
	orca_guard config/scripts/native-build/linux/verify-linux-glibc-floor.cjs \
		verifyLinuxGlibcFloor 'return'
	# orca-terminal-host is not built (see config/electron-builder.gentoo.cjs).
	orca_guard config/scripts/desktop-distribution/runtime-verification/verify-packaged-rust-terminal-host.cjs \
		verifyPackagedRustTerminalHostBoots 'return'
	use wayland || orca_guard config/wayland-clipboard-resources.cjs \
		finalizePackagedWaylandClipboard 'return'
	# The pinned Node is not downloaded: the ebuild links resources/node-runtime to the system
	# one.
	orca_guard config/scripts/desktop-distribution/linux/appimage-node-runtime.cjs \
		placeAppImageNodeRuntime 'return null'
	# It runs the app headless to fill a V8 code cache, which only fits the exact Electron
	# binary: the system one is updated apart from Orca, and the cache would go stale in /usr.
	orca_guard config/scripts/generate-node-compile-cache.cjs \
		generateNodeCompileCache 'return { skipped: true }'

	# orcad, the Node.js server, runs on the system Node and builds offline. Its native
	# addons target N-API 8, so the headers of that Node build them for any Node 24 or newer.
	local orcad=config/scripts/orcad-distribution
	orca_guard ${orcad}/prebuilds/pinned-node-downloads.mjs \
		preparePinnedNodeDir 'return process.env.ORCA_SYSTEM_NODEDIR'
	orca_guard ${orcad}/prebuilds/pinned-node-downloads.mjs \
		ensurePinnedNodeExecutable 'return process.env.ORCA_SYSTEM_NODE'
	orca_guard ${orcad}/prebuilds/build-orcad-node.mjs placeRuntime 'return null'
	# orca-terminal-host is not built (see orca_compile_gui). No target ships it, so that
	# neither the prebuild of orcad, which would build it with cargo, nor its version hash nor
	# the installs on SSH hosts expect it: orcad runs node-pty on the system Node without it.
	local artifacts=src/shared/remote-runtime/orcad-distribution/orcad-artifacts.ts
	sed -i '/^export const orcadTargetShipsTerminalHost = /s/=>$/=> false \&\&/' ${artifacts} || die
	grep -q '^export const orcadTargetShipsTerminalHost = .*=> false &&$' ${artifacts} ||
		die "No orcadTargetShipsTerminalHost in ${artifacts}"
	# The watcher binary is the one of node_modules, not a download from the npm registry.
	orca_guard ${orcad}/server-bundle/orcad-watcher-package.mjs materializeWatcherPackage \
		'return require.resolve(`@parcel/watcher-${target}/watcher.node`)'
	# The template has only the target of this host, the one that can be built here.
	orca_guard ${orcad}/template/verify-packaged-orcad-template.cjs verifyPackagedOrcadTemplate \
		"targets = Object.keys(readManifest(join(resourcesDir, 'orcad-template'))?.targets ?? {})"
	# The server: its launcher runs the Node it bundles, here a link to the system one, and its
	# slot records "system" instead of the pinned Node, so that orcad accepts any Node 24 or
	# newer. The template keeps the pinned one, which SSH deployments install on the remote
	# host.
	local server=${orcad}/server-artifact/pack-orcad-server-artifact.mjs
	orca_guard ${server} copyVerified \
		'if (source === process.env.ORCA_SYSTEM_NODE) {' \
		'  mkdirSync(dirname(destination), { recursive: true })' \
		"  return process.getBuiltinModule('node:fs').symlinkSync(source, destination)" \
		'}' \
		'if (destination.endsWith(`/${gentooRuntimeMarker}`)) {' \
		"  return writeFileSync(destination, 'system\\n')" \
		'}'
	orca_guard ${server} copyNodeLicense 'return'
	cat >> ${server} <<-'EOF' || die
		import { ORCAD_NODE_RUNTIME_MARKER_FILENAME as gentooRuntimeMarker }
			from '../../../../src/shared/remote-runtime/orcad-distribution/orcad-artifacts.ts'
	EOF
	orca_guard src/main/orcad/launcher.cjs resolveBundledRuntime \
		"if (readMarker(directory, BUILD.files.runtimeMarker) === 'system') {" \
		'  return null' \
		'}'
	orca_guard src/main/orcad/runtime-launch/orcad-bundled-runtime.ts resolveBundledOrcadRuntime \
		'const gentooMarker = join(directory, ORCAD_NODE_RUNTIME_MARKER_FILENAME)' \
		"if (existsSync(gentooMarker) && readFileSync(gentooMarker, 'utf8').trim() === 'system') {" \
		'  return null' \
		'}'

	if use gui; then
		# The app is built for that Electron: on a new major it would run on an
		# older runtime than its code expects.
		local electron
		electron=$(node -p 'require("./package.json").devDependencies.electron') ||
			die "Failed to read the Electron version of package.json"
		[[ ${electron%%.*} == "${ELECTRON_SLOT}" ]] ||
			die "package.json pins Electron ${electron}, but ELECTRON_SLOT is ${ELECTRON_SLOT}"
	fi
}

src_compile() {
	local node_prefix
	node_prefix=$(node -p 'path.resolve(process.execPath, "../..")') ||
		die "Failed to find the prefix of node"

	# config/pnpmfile.cjs links the dependencies from a store shared by the
	# user unless it runs under CI.
	export CI=true
	# The official skills that the app installs clone this commit, which git
	# archive stamps in the release tarball.
	ORCA_BUILD_SOURCE_COMMIT=$(gzip -dc "${DISTDIR}/${P}.tar.gz" | head -c 1024 | git get-tar-commit-id)
	[[ ${ORCA_BUILD_SOURCE_COMMIT} =~ ^[0-9a-f]{40}$ ]] ||
		die "Failed to read the commit of ${P}.tar.gz"
	export ORCA_BUILD_SOURCE_COMMIT
	# See the guards of src_prepare: no pinned Node, no downloads.
	export ORCA_SYSTEM_NODE="${EPREFIX}/usr/bin/node"
	export ORCA_SYSTEM_NODEDIR="${node_prefix}"
	# The default, Bun, needs the binary that its postinstall step links.
	export ORCA_CLI_BUILD_COMPILER=tsrs
	export ELECTRON_SKIP_BINARY_DOWNLOAD=1 PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
	export EXPO_NO_TELEMETRY=1 EXPO_OFFLINE=1
	tc-export AR CC CXX
	# The terminal daemon that the build checks names its process.
	addpredict /proc/self/comm

	enpm run build:packages || die "build:packages failed"
	# build:cli without prepare:cli-output, which links orca-dev into
	# /usr/local/bin.
	node config/scripts/cli-build/build-cli.mjs || die "Failed to build the CLI"
	node config/scripts/cli-build/verify-cli-bin.mjs --fix-executable --fix-package-json ||
		die "Failed to verify the CLI"
	# The postinstall step of the mobile workspace generates sources of the
	# web client.
	enpm --dir mobile run postinstall || die "Failed to prepare the mobile workspace"
	# build:mobile-web without its verify step, which builds the bundle twice
	# more and requires the same buildId: esbuild emits __toESM(m, 1) or
	# __toESM(m) for a module of react-native-reanimated depending on a race,
	# so one build in twenty differs and about one emerge in seven failed.
	node config/scripts/build/mobile-web-app/build-mobile-web-app-bundle.mjs ||
		die "Failed to build the mobile web client"
	# Upstream compiles the C helpers of orcad with -Werror and links them
	# statically on a glibc newer than its floor: this compiler, the cc of
	# PATH and CC for that build, drops both and adds the flags of the user.
	mkdir "${T}"/orca-cc || die
	cat > "${T}"/orca-cc/cc <<-EOF || die
		#!/bin/sh
		for arg do
			shift
			case \${arg} in
				-Werror|-static) ;;
				*) set -- "\$@" "\${arg}" ;;
			esac
		done
		exec $(tc-getCC) "\$@" ${CPPFLAGS} ${CFLAGS} ${LDFLAGS}
	EOF
	chmod +x "${T}"/orca-cc/cc || die
	# orcad for this host. The server runs it, and the desktop app serves
	# with it and copies it to SSH hosts of the same target; Orca builds the
	# other targets on the remote host itself.
	CC="${T}"/orca-cc/cc PATH="${T}/orca-cc:${PATH}" \
		enpm run build:orcad-template --targets "${ORCA_TARGET}" ||
		die "build:orcad-template failed"

	if use server; then
		node config/scripts/orcad-distribution/server-artifact/pack-orcad-server-artifact.mjs \
			--template out/orcad-template --target "${ORCA_TARGET}" --out-dir out/orca-server ||
			die "Failed to pack the server"
		mkdir "${WORKDIR}"/server || die
		tar -xzf out/orca-server/orca-server-linux-x64.tar.gz --strip-components=1 \
			-C "${WORKDIR}"/server || die
	fi

	use gui && orca_compile_gui
}

orca_compile_gui() {
	local electron="${EPREFIX}/opt/electron-bin-${ELECTRON_SLOT}"

	# Build tools that require('electron') get the system runtime.
	export ELECTRON_OVERRIDE_DIST_PATH="${electron}"

	enpm run build:electron-vite || die "build:electron-vite failed"
	enpm run verify:built-skills-cli || die "verify:built-skills-cli failed"
	enpm run build:web-from-renderer || die "build:web-from-renderer failed"

	# node-pty is the one native addon of the app on Linux. Upstream rebuilds
	# it in its postinstall step, which first fetches Electron; it targets
	# N-API, so the headers of the system Electron are enough.
	local pty
	pty=$(readlink -f node_modules/node-pty) || die
	pushd "${pty}" >/dev/null || die
	node "${S}"/node_modules/node-gyp/bin/node-gyp.js rebuild --jobs "$(get_makeopts_jobs)" \
		--nodedir="${electron}/node_headers" || die "Failed to build node-pty"
	popd >/dev/null || die

	# Upstream builds these helpers in Docker for an old glibc; build them
	# here where the extraResources of electron-builder expect them.
	local cc
	cc=$(tc-getCC)
	mkdir -p native/provider-exec/.build/linux-x64 native/journal-file-lock/.build/x64 || die
	${cc} ${CPPFLAGS} ${CFLAGS} ${LDFLAGS} -std=c11 native/provider-exec/provider-exec.c \
		-o native/provider-exec/.build/linux-x64/orca-provider-exec || die
	${cc} ${CPPFLAGS} ${CFLAGS} ${LDFLAGS} native/journal-file-lock/main.c \
		-o native/journal-file-lock/.build/x64/journal-file-lock || die
	# orca-sidecar, the Rust file watcher, and orca-terminal-host, the Rust PTY
	# daemon, need crates that are not fetched: their directories stay empty,
	# as upstream leaves them without cargo, and the app uses its Node watcher
	# and daemon, as they do whenever the Rust binaries are missing.
	mkdir -p native/{orca-sidecar,orca-terminal-host}/.build/linux-x64 || die
	if use wayland; then
		mkdir -p native/wayland-clipboard/.build/x64 || die
		${cc} ${CPPFLAGS} ${CFLAGS} ${LDFLAGS} native/wayland-clipboard/wayland-clipboard.c \
			native/wayland-clipboard/x11-clipboard-publisher.c -ldl \
			-o native/wayland-clipboard/.build/x64/orca-wayland-clipboard || die
	fi

	# electron-builder copies the whole runtime, and the build user cannot read
	# the setuid chrome-sandbox. Only the resources of that copy are installed.
	cp -rs "${electron}" "${T}"/electron-dist || die
	rm "${T}"/electron-dist/chrome-sandbox || die

	# --dir: only the unpacked app, no AppImage, deb or rpm (nor the fpm and
	# 7-Zip downloads they need).
	node node_modules/electron-builder/cli.js --config config/electron-builder.gentoo.cjs \
		--dir --publish=never --config.electronDist="${T}"/electron-dist ||
		die "electron-builder failed"
}

# @USAGE: <directory in ${ED}>
# The app looks for rg only at its own path, never in PATH: point those
# copies to the system ripgrep and drop the ones of other platforms.
orca_link_ripgrep() {
	local rg
	find "${ED}${1}" -type d \( -path '*/ripgrep/darwin-*' -o -path '*/ripgrep/win32-*' \
		-o -path '*/ripgrep/linux-arm64*' \) -prune -exec rm -r {} + || die
	while IFS= read -r -d '' rg; do
		rm "${rg}" || die
		dosym -r /usr/bin/rg "${rg#"${ED}"}"
	done < <(find "${ED}${1}" -type f -name rg -path '*ripgrep*' -print0)
}

src_install() {
	local dir="/usr/$(get_libdir)/${PN}"

	einstalldocs

	if use server; then
		dodir "${dir}"
		cp -a "${WORKDIR}"/server "${ED}${dir}"/server || die
		orca_link_ripgrep "${dir}"/server

		local server="${EPREFIX}${dir}/server/bin/orca-ide"
		sed "s|@ORCA_SERVER@|${server}|" "${FILESDIR}"/orca-ide.initd > "${T}"/orca-ide || die
		doinitd "${T}"/orca-ide
		newconfd "${FILESDIR}"/orca-ide.confd orca-ide
		sed "s|@ORCA_SERVER@|${server}|" "${FILESDIR}"/orca-ide_at.service \
			> "${T}"/orca-ide@.service || die
		systemd_dounit "${T}"/orca-ide@.service

		use gui || dosym -r "${dir}"/server/bin/orca-ide /usr/bin/orca-ide
	fi

	if use gui; then
		# electron-builder --dir laid out a whole app; Electron itself comes
		# from dev-util/electron-bin, so only its resources are needed.
		dodir "${dir}"
		cp -a dist/linux-unpacked/resources "${ED}${dir}"/resources || die
		# The default app of the Electron runtime, the musl build of koffi and
		# the intermediate objects of node-gyp are not used.
		rm -r "${ED}${dir}"/resources/default_app.asar \
			"${ED}${dir}"/resources/node_modules/@koromix/koffi-linux-x64/musl_x64 || die
		find "${ED}${dir}"/resources -type d -name obj.target -path '*/build/Release/*' \
			-prune -exec rm -r {} + || die
		insinto "${dir}"/resources
		doins "${FILESDIR}"/resources-path-override.cjs

		sed -e "s|@ELECTRON@|${EPREFIX}/opt/electron-bin-${ELECTRON_SLOT}/electron|" \
			-e "s|@APPDIR@|${EPREFIX}${dir}|g" "${FILESDIR}"/orca-ide-launcher \
			> "${T}"/orca-ide || die
		exeinto "${dir}"
		doexe "${T}"/orca-ide

		# The terminal daemon runs on this Node, bundled upstream.
		dosym -r /usr/bin/node "${dir}"/resources/node-runtime/bin/node
		orca_link_ripgrep "${dir}"/resources
		# Orca checks the template against its checksums before copying it to a host.
		dostrip -x "${dir}"/resources/orcad-template
		dosym -r "${dir}"/resources/bin/orca-ide /usr/bin/orca-ide

		# By absolute path: icon themes such as Faenza provide an "orca" icon
		# (the screen reader), which the name lookup would fall back to.
		newicon resources/build/icon.png ${PN}.png
		newicon -s 256 resources/icon.png ${PN}.png
		make_desktop_entry "${EPREFIX}${dir}/orca-ide %U" Orca \
			"${EPREFIX}/usr/share/pixmaps/${PN}.png" "Development" "StartupWMClass=orca"
	fi
}

pkg_postinst() {
	xdg_pkg_postinst

	if use server; then
		elog "The server runs as the user whose repositories and agents it serves:"
		elog "  OpenRC:  ln -s orca-ide /etc/init.d/orca-ide.<user>"
		elog "           rc-update add orca-ide.<user> default"
		elog "  systemd: systemctl enable --now orca-ide@<user>.service"
		elog "It listens on 127.0.0.1 by default; set the address in"
		elog "/etc/conf.d/orca-ide (or with systemctl edit) and pair a client with"
		elog "  orca-ide pair --address <address>"
		elog "as that user. Do not expose the port to the Internet."
		elog "The memory limits of ORCA_TERMINAL_MEMORY_MAX need systemd with a user"
		elog "manager that outlives logout: loginctl enable-linger <user>."
	fi
	optfeature "the Claude Code agent" dev-util/claude-code
	optfeature "the Codex agent" dev-util/codex-bin
	optfeature "the OpenCode agent" dev-util/opencode-bin
	if use gui; then
		optfeature "speech to text on the GPU" media-libs/vulkan-loader
		optfeature "computer use on X11" \
			"dev-python/pygobject app-accessibility/at-spi2-core[introspection] x11-misc/xdotool x11-misc/xclip"
	fi
}
