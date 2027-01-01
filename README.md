# inode64-overlay

Gentoo Portage ebuilds for server administration, backups, networking and development.

## Featured packages

| Package | What you can do |
| --- | --- |
| [app-admin/sermo](app-admin/sermo/) | Check service health and review restart decisions with [Sermo](https://github.com/inode64/Sermo). |
| [app-backup/virtkeep](app-backup/virtkeep/) | Back up running libvirt machines in Restic with [virtkeep](https://github.com/inode64/virtkeep). |
| [app-forensics/fsledger](app-forensics/fsledger/) | Record who changed a file, and what changed, with [fsledger](https://github.com/inode64/fsledger). |
| [app-portage/glus](app-portage/glus/) | Run package diagnostics and plan Gentoo maintenance with [glus](https://github.com/inode64/glus). |
| [dev-util/ui-spec](dev-util/ui-spec/) | Annotate a web page and hand the changes to an AI assistant with [UI Spec](https://github.com/inode64/ui-spec). |
| [net-analyzer/netbrida](net-analyzer/netbrida/) | Manage and watch the devices of a LAN with [netbrida](https://github.com/inode64/netbrida). |
| [sys-kernel/kernel-config](sys-kernel/kernel-config/) | Trim and tune a kernel configuration with [kernel-config](https://github.com/inode64/kernel-config). |

The packages are in testing (`~amd64`), so accept that keyword for the ones you install. Each one also has a live
ebuild (`9999`), which builds the `main` branch from Git and needs `**`.

## Add the overlay

The overlay is in the official list of Gentoo repositories.

```sh
emerge --ask --noreplace app-eselect/eselect-repository dev-vcs/git
eselect repository enable inode64-overlay
emaint sync -r inode64-overlay
```

Without `eselect repository`, save [inode64.conf](inode64.conf) in `/etc/portage/repos.conf/` and run the last command.
The section must be called `inode64-overlay`, the name of the repository.

Then accept the keyword of a package and install it, for example glus.

```sh
mkdir -p /etc/portage/package.accept_keywords
echo 'app-portage/glus ~amd64' >> /etc/portage/package.accept_keywords/inode64
emerge --ask app-portage/glus
```

For Layman, copy [layman/inode64.xml](layman/inode64.xml) to `/etc/layman/overlays/inode64.xml`.
