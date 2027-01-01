#!/bin/bash

search_dir=$1
cp=$2
old_version=$3
new_version=$4
new_sha=${5:-}
old_sha=${6:-}
hash_date=${7:-}

ebuild="$(echo "$cp"|cut -d/ -f2)"
# livecheck names an archive of the version mode after ${P}, so a revision
# (2.14.4-r1) keeps the archive name of its version.
new_pv=${new_version%-r[0-9]*}
distdir="$(portageq envvar DISTDIR 2>/dev/null)"

. /etc/portage/inode64.conf

# livecheck only learns that an upload failed from the exit status, but a
# package with two archives must still try to upload the second one.
status=0
upload() {
	rsync -av "${distdir}/$1" "$INODE64_OVERLAY_REPO" || status=$?
}

if [ "$cp" == "app-backup/backrest" ] || \
    [ "$cp" == "app-metrics/alloy" ] || \
    [ "$cp" == "app-misc/node-red" ] || \
    [ "$cp" == "dev-lang/typescript" ] || \
    [ "$cp" == "dev-util/locust" ] || \
    [ "$cp" == "dev-util/openchamber" ] || \
    [ "$cp" == "dev-util/rulesync" ] || \
    [ "$cp" == "mail-mta/mailpit" ] || \
    [ "$cp" == "sys-process/pm2" ] || \
    [ "$cp" == "www-apps/guacamole-client" ] ; then
	upload "${ebuild}-${new_pv}-node_modules.tar.xz"
fi

# With "archive_mode": "lockfile" the archive is ${PN}-<digest><suffix>, such as
# ${PN}-<digest>-vendor.tar.xz, and versions with the same dependencies share
# it. rsync skips one that is already published.
upload_lockfile() {
	local suffix=$1 archive
	# ${PN} is matched literally, as the ebuild writes it.
	# shellcheck disable=SC2016
	archive=$(sed -n 's|.*/${PN}\(-[0-9a-f]\{16\}'"${suffix//./\\.}"'\).*|'"${ebuild}"'\1|p' \
		"${search_dir}/${cp}/${ebuild}-${new_version}.ebuild")
	if [ -n "$archive" ]; then
		upload "$archive"
	else
		echo "No lockfile-named ${suffix} archive in ${cp}-${new_version}" >&2
		status=1
	fi
}

if [ "$cp" == "app-misc/zigbee2mqtt" ] || \
    [ "$cp" == "dev-util/orca-ide" ] ; then
	upload_lockfile -node_modules.tar.xz
fi

if [ "$cp" == "dev-util/osv-scanner" ]; then
	upload_lockfile -vendor.tar.xz
fi

if [ "$cp" == "app-admin/sermo" ] || \
    [ "$cp" == "app-backup/autorestic" ] || \
    [ "$cp" == "app-backup/backrest" ] || \
    [ "$cp" == "app-backup/wal-g" ] || \
    [ "$cp" == "app-backup/rest-server" ] || \
    [ "$cp" == "app-backup/resticprofile" ] || \
    [ "$cp" == "app-backup/virtkeep" ] || \
    [ "$cp" == "app-forensics/fsledger" ] || \
    [ "$cp" == "app-metrics/alloy" ] || \
    [ "$cp" == "app-metrics/mcp-grafana" ] || \
    [ "$cp" == "app-metrics/mysqld_exporter" ] || \
    [ "$cp" == "app-metrics/varnish_exporter" ] || \
    [ "$cp" == "app-portage/glus" ] || \
    [ "$cp" == "dev-php/composer" ] || \
    [ "$cp" == "mail-mta/mailpit" ] || \
    [ "$cp" == "media-video/go2rtc" ] || \
    [ "$cp" == "net-analyzer/netbrida" ] || \
    [ "$cp" == "sys-process/runitor" ] || \
    [ "$cp" == "net-vpn/nebula-mesh" ] || \
    [ "$cp" == "net-vpn/nebula" ] ; then
	upload "${ebuild}-${new_pv}-vendor.tar.xz"
fi

if [ "$cp" == "www-apps/guacamole-client" ]; then
	upload "${ebuild}-${new_pv}-mvn.tar.xz"
fi

if [ "$cp" == "app-forensics/loki-rs" ] || \
    [ "$cp" == "dev-python/jiter" ] || \
    [ "$cp" == "dev-util/zizmor" ] || \
    [ "$cp" == "sys-apps/pnpm" ] ; then
	upload "${ebuild}-${new_pv}-crates.tar.xz"
fi

exit "$status"
