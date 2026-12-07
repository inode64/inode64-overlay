// Gentoo: the electron-builder configuration of upstream, for the unpacked app (--dir) that
// the ebuild builds against the system Electron. It replaces the hooks of the configuration
// instead of patching a file that changes in every release; the functions it imports that only
// fit the upstream release builds are disabled by the ebuild (see orca_guard).
'use strict'

const { existsSync, rmSync, writeFileSync } = require('node:fs')
const { join } = require('node:path')

const config = require('./electron-builder.config.cjs')

// It builds the native helpers in Docker for the glibc floor of the AppImage and the Rust ones
// with cargo. The ebuild builds the C helpers on the host and leaves out the Rust ones.
config.beforePack = () => {}

// It fetches Electron into node_modules to rebuild node-pty, which the ebuild has built against
// the system Electron; returning false also keeps electron-builder from rebuilding it.
config.beforeBuild = () => false

// afterPack requires orca-terminal-host, the Rust PTY daemon, whose crates are not fetched.
// The app runs its Node daemon without it (the Rust one is opt-in on Linux), so a placeholder
// stands in while afterPack runs and does not ship.
const { afterPack } = config
config.afterPack = async (context) => {
  const terminalHost = join(context.appOutDir, 'resources', 'bin', 'orca-terminal-host')
  writeFileSync(terminalHost, '')
  try {
    await afterPack(context)
  } finally {
    rmSync(terminalHost)
  }
}

// The ebuild builds the Wayland clipboard helper only with USE=wayland.
if (!existsSync(join(__dirname, '..', 'native', 'wayland-clipboard', '.build'))) {
  config.linux.extraResources = config.linux.extraResources.filter(
    (resource) => !String(resource.from ?? resource).includes('wayland-clipboard')
  )
}

module.exports = config
