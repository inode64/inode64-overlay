# Copyright 2019-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: nodejs.eclass
# @MAINTAINER:
# Fco. Javier Félix <web@inode64.com>
# @AUTHOR:
# Fco. Javier Félix <web@inode64.com>
# @SUPPORTED_EAPIS: 8 9
# @BLURB: An eclass for build NodeJS projects
# @DESCRIPTION:
# An eclass providing functions to build NodeJS projects
#
# Credits and ideas from:
#   Initial version from:
#       https://github.com/gentoo/gentoo/pull/930/files
#       https://github.com/samuelbernardo/ssnb-overlay/blob/master/eclass/npm.eclass
#       https://github.com/gentoo-mirror/lanodanOverlay/blob/master/eclass/nodejs.eclass
#       https://github.com/Tatsh/tatsh-overlay/blob/master/eclass/yarn.eclass
#
# Build package for node_modules:
#   npm:
#       npm install --audit false --color false --foreground-scripts --progress false --verbose --ignore-scripts
#
#   pnpm:
#       CI=true pnpm install --frozen-lockfile --ignore-scripts
#
#   yarn:
#       yarn install --color false --foreground-scripts --progress false --verbose --ignore-scripts
#
#   Create archive in tar:
#       tar --create --auto-compress --file foo-1-node_modules.tar.xz foo-1/node_modules/
#
# livecheck builds the archive with every node_modules the installs create,
# and with archive_mode set to "lockfile" names it after the lockfiles, see
# nodejs_unpack.

if [[ -z ${_NODEJS_ECLASS} ]]; then
	_NODEJS_ECLASS=1

case ${EAPI} in
    8|9) ;;
    *) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

# @ECLASS_VARIABLE: NODEJS_MANAGER
# @PRE_INHERIT
# @DESCRIPTION:
# Specify a NodeJS package manager to use. ( npm | pnpm | yarn )
# The default is set to "npm".
: "${NODEJS_MANAGER:=npm}"

# @ECLASS_VARIABLE: NODEJS_FILES
# @INTERNAL
# @DESCRIPTION:
# Files and directories that usually come in a standard NodeJS/npm module.
NODEJS_FILES="babel.config.js babel.config.json bin cli.js dist index.js lib node_modules package.json"

# @ECLASS_VARIABLE: NODEJS_REMOVE_TYPES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Set to a non-empty value to also drop the TypeScript declarations (*.d.ts
# and its .cts/.mts variants). They are read by the compiler when building
# against a package, never at run time, so an application can do without
# them. Leave it unset for a package meant to be compiled against, such as
# dev-lang/typescript, whose declarations are part of what it ships.

# @ECLASS_VARIABLE: NODEJS_EXTRA_FILES
# @DESCRIPTION:
# If additional dist files are present in the NodeJS/npm module that are not
# listed in NODEJS_FILES, then this is the place to put them in.
# Can be either files, or directories.
# Example: NODEJS_EXTRA_FILES="rigger.js modules"

# @ECLASS_VARIABLE: mynpmargs
# @DEFAULT_UNSET
# @DESCRIPTION:
# Optional array of extra arguments that the ebuild passes to every npm, pnpm
# or yarn invocation made through enpm.

case ${NODEJS_MANAGER} in
    npm)
        BDEPEND+=" net-libs/nodejs[npm]"
        ;;
    pnpm)
        # pnpm already depends on the node it runs the scripts with.
        BDEPEND+=" sys-apps/pnpm"
        ;;
    yarn)
        BDEPEND+=" || ( net-libs/nodejs[corepack] sys-apps/yarn )"
        ;;
    *)
        eerror "Unknown value for \${NODEJS_MANAGER}"
        die "Value ${NODEJS_MANAGER} is not supported"
        ;;
esac

# @FUNCTION: nodejs_version
# @DESCRIPTION:
# Returns the package version
nodejs_version() {
    node -p "require('./package.json').version" || die "Failed to extract version from package.json"
}

# @FUNCTION: nodejs_package
# @DESCRIPTION:
# Returns the package name
nodejs_package() {
    node -p "require('./package.json').name" || die "Failed to extract package name from package.json"
}

# @FUNCTION: nodejs_has_test
# @DESCRIPTION:
# Returns true if test script exist
nodejs_has_test() {
    node -p "if (require('./package.json').scripts?.test === undefined) { process.exit(1) }" &>/dev/null
}

# @FUNCTION: nodejs_has_build
# @DESCRIPTION:
# Returns true if build script exist
nodejs_has_build() {
    node -p "if (require('./package.json').scripts?.build === undefined) { process.exit(1) }" &>/dev/null
}

# @FUNCTION: nodejs_has_bin
# @DESCRIPTION:
# Returns true if bin exist
nodejs_has_bin() {
    node -p "if (require('./package.json').bin === undefined) { process.exit(1) }" &>/dev/null
}

# @FUNCTION: nodejs_install_bin
# @DESCRIPTION:
# Install binary files
nodejs_install_bin() {
    debug-print-function "${FUNCNAME[0]}" "${@}"

    # Create a proper destination
    local module_path
    module_path="$(nodejs_modules)"
    [[ -z "${module_path}" ]] && die "Failed to determine module path"

    # Use node to safely parse the bin entries. The field is either a string,
    # and then the unscoped package name is the command, or an object mapping
    # command names to paths.
    local bins
    bins=$(node -e '
        const pkg = require("./package.json");
        const bin = typeof pkg.bin === "string"
            ? { [pkg.name.replace(/^@[^/]+\//, "")]: pkg.bin }
            : pkg.bin;
        for (const [name, file] of Object.entries(bin)) {
            console.log(name + "\t" + file.replace(/^\.\//, ""));
        }
    ') || die "Failed to parse the bin entries of package.json"

    local key value dir
    while IFS=$'\t' read -r key value; do
        [[ -n "${key}" && -n "${value}" ]] || continue

        # enpm_install() already copied whatever NODEJS_FILES covers, so only
        # install the entries that live outside of it. Copying unconditionally
        # would flatten the path and leave a stray duplicate behind.
        if [[ ! -e "${ED}/${module_path}/${value}" ]]; then
            dir="${value%/*}"
            [[ "${dir}" == "${value}" ]] && dir=""

            insinto "${module_path}${dir:+/${dir}}"
            doins "${value}"
        fi

        fperms +x "${module_path}/${value}"
        dosym -r "${module_path}/${value}" "/usr/bin/${key}"
    done <<<"${bins}"
}

# @FUNCTION: nodejs_modules
# @DESCRIPTION:
# Returns location where to install NodeJS
nodejs_modules() {
    local package_name
    package_name=$(nodejs_package)
    [[ -z "${package_name}" ]] && die "Failed to determine package name"

    # shellcheck disable=SC2046
    echo "/usr/$(get_libdir)/node_modules/${package_name}"
}

# @FUNCTION: nodejs_has_package
# @DESCRIPTION:
# Returns true (0) if is a package
nodejs_has_package() {
    [[ -d package ]]
}

# @FUNCTION: nodejs_docs
# @DESCRIPTION:
# Install docs usually found in NodeJS/NPM packages
nodejs_docs() {
    # An explicit DOCS from the ebuild replaces the guesswork below.
    if [[ ${DOCS} ]]; then
        einstalldocs
        return
    fi

    einfo "Installing documentation"

    local f
    for f in README* HISTORY* ChangeLog AUTHORS NEWS TODO CHANGES \
        THANKS BUGS FAQ CREDITS CHANGELOG* *.md; do
        # LICENSE already records the licenses, and the rest is addressed to
        # whoever contributes upstream, not to whoever runs the package.
        case ${f} in
            LICEN[CS]E*|COPYING*|CODE_OF_CONDUCT*|CONTRIBUTING*|GOVERNANCE*) continue ;;
        esac
        if [[ -s "${f}" ]]; then
            dodoc "${f}"
        fi
    done
}

# @FUNCTION: nodejs_remove_dev
# @INTERNAL
# @DESCRIPTION:
# Remove docs, licenses and development files
nodejs_remove_dev() {
    # examples is used in node-red , see bug (inode64/inode64-overlay#38)

    # Remove license files
    # shellcheck disable=SC2185
    find -type f -iregex '.*/\(...-\)?license\(-...\|-apache\)?\(\.\(md\|rtf\|txt\|markdown\|bsd\)\)?$' -delete || die

    # Remove documentation files
    # shellcheck disable=SC2185
    find -type f -iregex '.*/*.\.md$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*/\(readme\(.*\)?\|changelog\|roadmap\|security\|release\|contributors\|todo\|authors\)$' -delete || die

    # Remove TypeScript files
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(tsx\|jsx\|map\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -name tsconfig.json -delete || die
    # shellcheck disable=SC2185
    find -type f -name docker-compose.yml -delete || die
    # shellcheck disable=SC2185
    find -type f -iname CopyrightNotice.txt -delete || die

    # Remove misc files
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(editorconfig\|bak\|npmignore\|exe\|gitattributes\|ps1\|ds_store\|log\|pyc\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(travis.yml\|makefile\|jshintrc\|flake8\|mk\|env\|nycrc\|eslint.*\|coveralls.*\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(jscs.json\|jshintignore\|gitignore\|babelrc.*\|runkit_example.js\|airtap.yml\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(jekyll-metadata\|codeclimate.yml\|prettierrc.yaml\|drone.jsonnet\|mocharc.*\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iname makefile -delete || die
    # shellcheck disable=SC2185
    find -type f -name '*\~' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(orig\|rej\|keep\|gitkeep\|auto-changelog\)$' -delete || die
    # Lock files describe how a tree was resolved, which is already settled
    # once it is installed, and the rest is repository bookkeeping.
    # shellcheck disable=SC2185
    find -type f \( -name 'yarn.lock' -o -name 'package-lock.json' -o \
        -name 'pnpm-lock.yaml' -o -name 'CODEOWNERS' -o -iname 'codecov.yml' -o \
        -iname 'opslevel.yml' \) -delete || die

    if [[ -n ${NODEJS_REMOVE_TYPES} ]]; then
        # shellcheck disable=SC2185
        find -type f -iregex '.*\.d\.\(ts\|cts\|mts\)$' -delete || die
    fi

    # Additional files to remove
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(flow\|husky.*\|huskyrc\|lintstagedrc\|commitlintrc\|storybook.*\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(webpack.config.*\|rollup.config.*\|parcel.*\|grunt.*\|gulp.*\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(browserslist.*\|nvmrc\|dockerignore\|stylelintrc.*\|prettierignore\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*\.\(appveyor.yml\|circle.yml\|circleci.*\|dependabot.*\|renovate.*\)$' -delete || die
    # shellcheck disable=SC2185
    find -type f -iregex '.*/\(jest\.config\..*\|karma\.conf\..*\|ava\.config\..*\|jasmine\.json\)$' -delete || die
    # No rule on file names here. "sample", "demo", "fixture" and "benchmark"
    # are ordinary function names, and matching them by prefix takes real API
    # with them: lodash publishes sample.js and sampleSize.js, es-toolkit and
    # underscore do the same, and vitest ships a dist chunk called benchmark.
    # The directory rules below cover the development trees anyway.

    # Remove the prebuilt libraries meant for another system. A package that
    # vendors one library per target keeps them all side by side, named after
    # it, so the ones that can never be loaded here can go. Windows and macOS
    # never can; of the Linux ones drop the foreign libc and architectures.
    local foreign_libs=( -iname '*.dll' -o -iname '*.dylib' )

    if [[ ${CHOST} == *-musl* ]]; then
        foreign_libs+=( -o -iname '*[-_.]gnu.so' -o -iname '*[-_.]glibc.so' \
            -o -iname '*[-_.]gnu.node' -o -iname '*[-_.]glibc.node' )
    else
        foreign_libs+=( -o -iname '*[-_.]musl.so' -o -iname '*[-_.]musl.node' )
    fi

    # Only the tokens that cannot be mistaken for the native one, hence no
    # bare "x86" on amd64: it is a prefix of "x86_64". Missing a foreign
    # library only wastes space, deleting a native one breaks the package.
    local foreign_arches=() arch_token
    case ${ARCH} in
        amd64) foreign_arches=( aarch64 arm arm64 armhf armv6 armv7 armv8 i386 i686 ia32 ppc64 ppc64le riscv64 s390x ) ;;
        arm)   foreign_arches=( aarch64 amd64 arm64 i386 i686 ia32 ppc64 ppc64le riscv64 s390x x64 x86_64 ) ;;
        arm64) foreign_arches=( amd64 arm armhf armv6 armv7 i386 i686 ia32 ppc64 ppc64le riscv64 s390x x64 x86_64 ) ;;
        ppc64) foreign_arches=( aarch64 amd64 arm arm64 armhf armv6 armv7 armv8 i386 i686 ia32 riscv64 s390x x64 x86_64 ) ;;
        riscv) foreign_arches=( aarch64 amd64 arm arm64 armhf armv6 armv7 armv8 i386 i686 ia32 ppc64 ppc64le s390x x64 x86_64 ) ;;
        s390)  foreign_arches=( aarch64 amd64 arm arm64 armhf armv6 armv7 armv8 i386 i686 ia32 ppc64 ppc64le riscv64 x64 x86_64 ) ;;
        x86)   foreign_arches=( aarch64 arm arm64 armhf armv6 armv7 armv8 ppc64 ppc64le riscv64 s390x x64 x86_64 ) ;;
    esac

    for arch_token in "${foreign_arches[@]}"; do
        foreign_libs+=( -o -iname "*[-_]${arch_token}.so" -o -iname "*[-_]${arch_token}[-_]*.so" )
        foreign_libs+=( -o -iname "*[-_]${arch_token}.node" -o -iname "*[-_]${arch_token}[-_]*.node" )
    done

    # shellcheck disable=SC2185
    find -type f \( "${foreign_libs[@]}" \) -delete || die

    # The same goes for the trees of prebuilt binaries named after a
    # platform, either as one name (linux-arm64) or as one directory per
    # system and architecture (linux/arm64, as in 7zip-bin). Those of Windows,
    # macOS and Android can always go; of the Linux ones only the native
    # architecture and libc may stay, or an arm64 or musl system would lose
    # the very binaries it needs.
    local foreign_dirs=(
        -iwholename '*/android-arm' -o
        -iwholename '*/android-arm64' -o
        -iwholename '*/darwin-x64' -o
        -iwholename '*/darwin-x64+arm64' -o
        -iwholename '*/mac/arm64' -o
        -iwholename '*/mac/x64' -o
        -iwholename '*/win/arm64' -o
        -iwholename '*/win/ia32' -o
        -iwholename '*/win/x64' -o
        -iwholename '*/win32-arm64' -o
        -iwholename '*/win32-ia32' -o
        -iwholename '*/win32-x64'
    )

    for arch_token in "${foreign_arches[@]}"; do
        foreign_dirs+=( -o -iwholename "*/linux-${arch_token}" -o -iwholename "*/linux/${arch_token}" )
    done

    if [[ ${CHOST} == *-musl* ]]; then
        foreign_dirs+=( -o -iwholename '*/*-gnu' -o -iwholename '*/*-glibc' )
    else
        foreign_dirs+=( -o -iwholename '*/*-musl' )
    fi

    # Remove what node-gyp leaves behind in a native addon: only the compiled
    # .node under build/Release is needed at run time, the object files, the
    # generated makefiles and the C++ sources it was built from are not.
    #
    # Restrict the sweep to the packages that actually carry a binding.gyp.
    # Names such as "src" or "*.h" are ordinary elsewhere in the tree, and a
    # package that ships no addon may well need them.
    local addon_dir
    while IFS= read -r -d '' addon_dir; do
        addon_dir=${addon_dir%/binding.gyp}

        rm -rf "${addon_dir}"/build/Release/obj \
            "${addon_dir}"/build/Release/obj.target \
            "${addon_dir}"/build/Release/node-addon-api \
            "${addon_dir}"/build/deps \
            "${addon_dir}"/build/node_gyp_bins ||
            ewarn "Failed to remove the node-gyp intermediates of ${addon_dir}"
    done < <(find . -type f -name binding.gyp -print0)

    # The sources it was built from, on the other hand, can go tree wide.
    # Node loads none of these, and a package such as node-addon-api or nan
    # exists only to be compiled against, so it carries nothing else.
    # shellcheck disable=SC2185
    find -type f \
    \( \
        -name '*.a' -o \
        -name '*.c' -o \
        -name '*.cc' -o \
        -name '*.cpp' -o \
        -name '*.cxx' -o \
        -name '*.gyp' -o \
        -name '*.gypi' -o \
        -name '*.h' -o \
        -name '*.hpp' -o \
        -name '*.o' -o \
        -name '*.target.mk' -o \
        -name 'binding.Makefile' -o \
        -name 'gyp-mac-tool' \
    \) -delete || die

    # Remove tooling, build and foreign platform directories. None of these
    # names is ever part of a package's own code, so they can go at any depth.
    # Vitest keeps transformed modules in node_modules/.vitest-cache and
    # reports and attachments in .vitest; neither belongs in the installed tree.
    # shellcheck disable=SC2185
    find -type d \
    \( \
        -iwholename '*/.deps' -o \
        -iwholename '*/.github' -o \
        -iwholename '*/.idea' -o \
        -iwholename '*/.nyc_output' -o \
        -iwholename '*/.storybook' -o \
        -iwholename '*/.tscache' -o \
        -iwholename '*/.vitest' -o \
        -iwholename '*/.vitest-cache' -o \
        -iwholename '*/.vscode' -o \
        -iwholename '*/coverage' -o \
        -iwholename '*/git-hooks' -o \
        -iwholename '*/prebuilds' -o \
        -iwholename '*/storybook-static' -o \
        "${foreign_dirs[@]}" \
    \) \
    -exec rm -rvf {} + || ewarn "Failed to remove some directories"

    # Remove development directories.
    #
    # Unlike the names above, these are ordinary words that only mean
    # "development files" at the top level of a package. Deeper down they
    # belong to the code, for example yaml ships its document model in
    # dist/doc, and a dependency can simply be called test or docs. So only
    # prune a directory whose parent is a package root.
    local dev_dirs=() dev_dir
    while IFS= read -r -d '' dev_dir; do
        [[ -f "${dev_dir%/*}/package.json" ]] && dev_dirs+=( "${dev_dir}" )
    done < <(find . -type d \
    \( \
        -iwholename '*/benchmark' -o \
        -iwholename '*/benchmarks' -o \
        -iwholename '*/demo' -o \
        -iwholename '*/doc' -o \
        -iwholename '*/docs' -o \
        -iwholename '*/fixture' -o \
        -iwholename '*/fixtures' -o \
        -iwholename '*/man' -o \
        -iwholename '*/scripts' -o \
        -iwholename '*/test' -o \
        -iwholename '*/tests' \
    \) -print0)

    # find has walked the whole tree already, so removing entries is safe now.
    for dev_dir in "${dev_dirs[@]}"; do
        rm -rvf "${dev_dir}" || ewarn "Failed to remove ${dev_dir}"
    done

    # A "bin" entry can point into what went above, as the developer tools
    # of @openchamber/sdk in scripts/ do, and would leave its link in .bin
    # dangling.
    # shellcheck disable=SC2185
    find -path '*/.bin/*' -xtype l -delete || die

    # Everything above deletes files, which tends to leave whole directory
    # trees behind with nothing in them, for example the Windows only
    # third_party of node-pty. -delete implies -depth, so a parent left empty
    # by its children goes in the same pass.
    # shellcheck disable=SC2185
    find -mindepth 1 -type d -empty -delete || ewarn "Failed to remove some empty directories"
}

# @FUNCTION: enpm
# @DESCRIPTION:
# Packet manager execution wrapper
enpm() {
    debug-print-function "${FUNCNAME[0]}" "${@}"

    local npmargs

    if [[ -v mynpmargs && $(declare -p mynpmargs) != "declare -a"* ]]; then
        die "mynpmargs must be declared as array"
    fi

    npmargs=(
        --color false
        --foreground-scripts
        --offline
        --progress false
        --verbose
        "${mynpmargs[@]}"
    )

    case ${NODEJS_MANAGER} in
        npm)
            if ! type -P npm >/dev/null; then
                eerror "npm is required but not installed or not in PATH"
                die "npm not available"
            fi
            npmargs+=( --audit false )
            set -- npm "$@" "${npmargs[@]}"
            ;;
        pnpm)
            if ! type -P pnpm >/dev/null; then
                eerror "pnpm is required but not installed or not in PATH"
                die "pnpm not available"
            fi
            # Settings go through the environment: pnpm hands whatever
            # follows "run <script>" to the script. Without them pnpm fetches
            # the version pinned in packageManager, and before every script
            # checks node_modules with an install that, as the unpacked tree
            # was made with another store, purges it and fails offline.
            set -- env pnpm_config_offline=true \
                pnpm_config_manage_package_manager_versions=false \
                pnpm_config_verify_deps_before_run=false \
                pnpm "${mynpmargs[@]}" "$@"
            ;;
        yarn)
            if ! type -P yarn >/dev/null; then
                eerror "yarn is required but not installed or not in PATH"
                die "yarn not available"
            fi
            npmargs+=( --cache-folder ".cache" )
            set -- yarn "$@" "${npmargs[@]}"
            ;;
    esac

    # Callers decide whether a failure is fatal, so only log the command.
    echo "$@" >&2
    "$@"
}

# @FUNCTION: nodejs_unpack
# @USAGE: [directory]
# @DESCRIPTION:
# Unpack ${A} in ${WORKDIR}, except for the *-node_modules.tar.xz archives,
# which go into the given directory (${S} by default). It is meant for an
# ebuild whose livecheck.json sets "archive_mode": "lockfile". livecheck
# then names the archive after the lockfiles,
# ${PN}-<digest>-node_modules.tar.xz, so that versions with the same
# dependencies share it, and stores its paths relative to the directory of
# package.json instead of ${WORKDIR}. livecheck unpacks a new version without
# the archive, which may then be missing.
nodejs_unpack() {
    debug-print-function "${FUNCNAME[0]}" "${@}"

    local dir=${1:-${S}} archive
    local -a archives=()

    for archive in ${A}; do
        if [[ ${archive} == *-node_modules.tar.xz ]]; then
            archives+=( "${archive}" )
        else
            unpack "${archive}"
        fi
    done

    (( ${#archives[@]} )) || return 0

    pushd "${dir}" >/dev/null || die "Failed to change to ${dir} directory"
    unpack "${archives[@]}"
    popd >/dev/null || die
}

# @FUNCTION: nodejs_pnpm_prune
# @INTERNAL
# @DESCRIPTION:
# Remove the development dependencies from a node_modules made by pnpm.
# pnpm prune resolves the metadata of every package in the lockfile, the
# optional ones for other platforms included, and fails offline with an
# unpacked node_modules. pnpm list reads node_modules alone, so the entries of
# node_modules/.pnpm that it does not list as production dependencies are
# removed instead, and then the links and .bin scripts that pointed to them.
nodejs_pnpm_prune() {
    debug-print-function "${FUNCNAME[0]}"

    local list path entry shim target
    local -A production=()

    list=$(enpm list --prod --parseable --depth Infinity) || die "pnpm list failed"
    while IFS= read -r path; do
        [[ ${path} == */node_modules/.pnpm/* ]] || continue
        entry=${path#*/node_modules/.pnpm/}
        production[${entry%%/*}]=1
    done <<< "${list}"

    for path in node_modules/.pnpm/*/; do
        entry=${path%/}
        entry=${entry##*/}
        [[ ${entry} == node_modules || -n ${production[${entry}]+set} ]] && continue
        rm -r "${path}" || die "Failed to remove ${entry}"
    done

    find node_modules -xtype l -delete || die "Failed to remove the links to removed packages"

    # pnpm writes the .bin entries as shell scripts, not links: the script
    # that runs node on a file of a removed package goes too. pnpm 11 writes
    # "$basedir/<file>" and pnpm 12 "$basedir_abs"/'<file>'; a script in any
    # other form is kept.
    while IFS= read -r -d '' shim; do
        target=$(sed -n -E "s#^ *exec node +\"\\\$basedir(_abs\")?/'?([^\"']+).*#\\2#p" \
            "${shim}" | tail -n 1)
        if [[ -n ${target} && ! -e ${shim%/*}/${target} ]]; then
            rm "${shim}" || die "Failed to remove ${shim}"
        fi
    done < <(find node_modules -path '*/.bin/*' -type f -print0)
}

# @FUNCTION: enpm_clean
# @DESCRIPTION:
# Delete all unnecessary files
enpm_clean() {
    debug-print-function "${FUNCNAME[0]}" "${@}"

    local nodejs_files f

    einfo "Cleaning up unnecessary files"

    case ${NODEJS_MANAGER} in
        npm)
            enpm prune --omit=dev || die "npm prune failed"
            ;;
        pnpm)
            nodejs_pnpm_prune
            ;;
        yarn)
            enpm install --production || die "yarn install production failed"
            if type -P yarn >/dev/null && yarn --help | grep -q autoclean; then
                enpm autoclean --init || ewarn "yarn autoclean --init failed"
                enpm autoclean --force || ewarn "yarn autoclean --force failed"
            else
                ewarn "yarn autoclean not available, skipping additional cleanup"
            fi
            ;;
    esac

    nodejs_files="${NODEJS_FILES} ${NODEJS_EXTRA_FILES}"

    # Cleanups
    for f in ${nodejs_files}; do
        if [[ -d "${f}" ]]; then
            pushd "${f}" >/dev/null || die
            nodejs_remove_dev
            popd >/dev/null || die
        fi
    done
}

# @FUNCTION: enpm_install
# @DESCRIPTION:
# Install the files and folders necessary for the execution of NodeJS
enpm_install() {
    debug-print-function "${FUNCNAME[0]}" "${@}"

    local nodejs_files f
    local module_path pack_name

    einfo "Installing NodeJS module"

    module_path="$(nodejs_modules)"
    [[ -z "${module_path}" ]] && die "Failed to determine module path"

    if nodejs_has_package; then
        einfo "Installing packaged files..."
        pack_name="$(nodejs_package)"
        pack_name="${pack_name#@}"
        pack_name="${pack_name/\//-}"
        enpm --prefix "${ED}"/usr \
            install \
            "${pack_name}-$(nodejs_version).tgz" || die "install failed"
    fi

    nodejs_files="${NODEJS_FILES} ${NODEJS_EXTRA_FILES} $(nodejs_package).js"

    dodir "${module_path}"

    for f in ${nodejs_files}; do
        if [[ -e "${f}" ]]; then
            cp -r "${f}" "${ED}/${module_path}" || die "Failed to copy ${f}"
        fi
    done

    # npm tarballs often carry a stray execute bit on data files. Keep it only
    # on what can actually be run, ELF binaries and scripts, and decide that
    # before touching any bit: the executables shipped in the tarball, such as
    # the ripgrep of @vscode/ripgrep, must keep theirs.
    local magic
    while IFS= read -r -d '' f; do
        magic=
        LC_ALL=C read -r -n 4 -d '' magic < "${f}"
        if [[ ${magic} != $'\x7f'ELF && ${magic} != '#!'* ]]; then
            chmod a-x "${f}" || die "Failed to reset the permissions of ${f}"
        fi
    done < <(find "${ED}/${module_path}" -type f -perm /111 -print0)

    # Native addons are shared objects, installed 0755 like any library.
    find "${ED}/${module_path}" -type f -name '*.node' -exec chmod a+x {} + ||
        die "Failed to set the permissions of the native addons"

    if nodejs_has_bin; then
        einfo "Installing binary files..."
        nodejs_install_bin "$@"
    fi
}

fi
