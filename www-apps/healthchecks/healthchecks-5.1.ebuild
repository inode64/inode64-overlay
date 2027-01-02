# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
#DISTUTILS_USE_PEP517="no"
#inherit python-single-r1
#inherit distutils-r1
inherit python-single-r1 webapp optfeature

DESCRIPTION="A cron monitoring service and background task monitoring service"
HOMEPAGE="https://github.com/healthchecks/healthchecks"
SRC_URI="https://github.com/${PN}/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
KEYWORDS="~amd64"

IUSE="apache apprise inode64 mysql nginx postgres +sqlite"
PROPERTIES="test_network" # sends a test request
RESTRICT="test"
REQUIRED_USE="
	${PYTHON_REQUIRED_USE}
	|| ( mysql postgres sqlite )
"

DOCS=( README.md SECURITY.md )

RDEPEND="
	${PYTHON_DEPS}
	apache? ( www-apache/mod_wsgi[${PYTHON_SINGLE_USEDEP}] )
	nginx? ( www-servers/nginx )
	sqlite? ( $(python_gen_impl_dep sqlite) )
	$(python_gen_cond_dep '
		!apache? ( !nginx? ( www-servers/uwsgi[python,${PYTHON_USEDEP}] ) )
		apprise? ( dev-python/apprise[${PYTHON_USEDEP}] )
		mysql? ( dev-python/mysqlclient[${PYTHON_USEDEP}] )
		postgres? ( dev-python/psycopg[${PYTHON_USEDEP}] )
		dev-python/argon2-cffi[${PYTHON_USEDEP}]
		dev-python/cronsim[${PYTHON_USEDEP}]
		>=dev-python/django-6.1[${PYTHON_USEDEP}]
		dev-python/django-compressor[${PYTHON_USEDEP}]
		dev-python/django-stubs-ext[${PYTHON_USEDEP}]
		>=dev-python/fido2-2.3.0[${PYTHON_USEDEP}]
		dev-python/minismtpd[${PYTHON_USEDEP}]
		dev-python/oncalendar[${PYTHON_USEDEP}]
		dev-python/pycurl[${PYTHON_USEDEP}]
		dev-python/pydantic[${PYTHON_USEDEP}]
		dev-python/pyjwt[${PYTHON_USEDEP}]
		dev-python/pyotp[${PYTHON_USEDEP}]
		dev-python/segno[${PYTHON_USEDEP}]
		dev-python/statsd[${PYTHON_USEDEP}]
		dev-python/whitenoise[${PYTHON_USEDEP}]
	')
"
DEPEND="
	${RDEPEND}
"

pkg_setup() {
	python-single-r1_pkg_setup
	webapp_pkg_setup
}

src_prepare() {
	if use inode64; then
		PATCHES+=(
			"${FILESDIR}"/${PN}-5.0-inode64-slack.patch
			"${FILESDIR}"/${PN}-5.0-inode64-avisar-cada-ping.patch
		)
	fi

	default

	if use inode64; then
		# Email alerts in Spanish; Slack reuses the same texts
		cp "${FILESDIR}"/inode64/inode64_es.py hc/front/templatetags/ || die
		cp "${FILESDIR}"/inode64/alert-{subject,body-text,body-html}.html \
			templates/emails/ || die
	fi
}

src_test() {
	./manage.py test || die
}

src_compile() {
	local -x DEBUG=False SECRET_KEY=build-key

	if use inode64; then
		"${EPYTHON}" "${FILESDIR}"/inode64/merge-migrations.py || die
	fi
	# webapp-config ignores a failing migrate in the reconfig hook: stop here
	# if the migrations have several leaves or miss a model change.
	DB_NAME=:memory: ./manage.py makemigrations --check --dry-run \
		|| die "inconsistent migrations"

	./manage.py compress --force || die
	./manage.py collectstatic --no-input || die
}

src_install() {
	python_optimize hc
	python_fix_shebang manage.py

	mv hc/local_settings.py.example hc/local_settings.py || die

	webapp_src_preinst

	insinto "${MY_HTDOCSDIR}"

	doins manage.py
	doins CHANGELOG.md
	doins -r hc static static-collected templates

	webapp_hook_script "${FILESDIR}"/reconfig
	webapp_configfile "${MY_HTDOCSDIR}"/hc/local_settings.py

	local x
	for x in $(find templates/ -type f); do
		webapp_configfile "${MY_HTDOCSDIR}"/${x}
	done

	einstalldocs

	webapp_src_install

	newinitd "${FILESDIR}"/ht-sendalerts.initd ht-sendalerts
	newinitd "${FILESDIR}"/ht-sendreports.initd ht-sendreports
}

pkg_postinst() {
	webapp_pkg_postinst

	if use inode64; then
		elog "INODE64: alerts by email and Slack are in Spanish and each check has"
		elog "the option «Avisar de cada ping» (notify_every_ping). webapp-config runs"
		elog "'manage.py migrate', which adds api 0125_check_notify_every_ping."
		elog "Restart Apache and ht-sendalerts to load the new code."
	fi

	elog "webapp-config runs 'manage.py migrate' as the owner of the install dir,"
	elog "after moving migrations that are not part of the package (for example,"
	elog "from a 'makemigrations --merge' run on the server) to"
	elog "<vhost root>/local-migrations/. Do not create migrations on the server."

	optfeature "send Signal notifications\
	    https://blog.healthchecks.io/2023/01/how-healthchecks-sends-signal-notifications" \
	    net-im/signal-cli-bin
}
