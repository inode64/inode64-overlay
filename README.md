# inode64-overlay

Gentoo Portage ebuilds for server administration, backups, networking and development.

## Featured packages

| Package | What you can do |
| --- | --- |
| [app-admin/sermo](app-admin/sermo/) | Check service health and review restart decisions with [Sermo](https://github.com/inode64/Sermo). |
| [app-portage/glus](app-portage/glus/) | Run package diagnostics and plan Gentoo maintenance with [glus](https://github.com/inode64/glus). |

Both packages use live ebuilds (`9999`) that build from upstream Git. Review the ebuild and dependencies before installing.

## Add the overlay

Save this configuration in `/etc/portage/repos.conf/inode64.conf`.

```ini
[inode64]
location = /var/db/repos/inode64
sync-type = git
sync-uri = https://github.com/inode64/inode64-overlay.git
auto-sync = yes
sync-rsync-verify-metamanifest = no
```

Sync the overlay and preview the package selection.

```sh
emerge --sync inode64
emerge --pretend --verbose app-admin/sermo::inode64 app-portage/glus::inode64
```

For Layman, copy [layman/inode64.xml](layman/inode64.xml) to `/etc/layman/overlays/inode64.xml`.
