#!/bin/sh
set -e

# first arg is `-f` or `--some-option`
# or first arg is `something.conf`
if [ "${1#-}" != "$1" ] || [ "${1%.conf}" != "$1" ]; then
	set -- valkey-server "$@"
fi

# allow the container to be started with `--user`
if [ "$1" = 'valkey-server' ]; then
	if [ "$(id -u)" = '0' ]; then
		find . \! -user valkey -exec chown valkey '{}' +
		exec setpriv --reuid=valkey --regid=valkey --clear-groups -- "$0" "$@"
	else
		if [ ! -w . ]; then
			echo >&2 "warning: directory '$(pwd)' is not writable by current user ($(id -u))"
			echo >&2 "  If persistence is enabled, this will cause errors. Check mount permissions or run as root to allow chown"
		fi
	fi
fi

# set an appropriate umask (if one isn't set already)
um="$(umask)"
if [ "$um" = '0022' ]; then
	umask 0077
fi
# VALKEY_EXTRA_FLAGS holds server options; this image sets it to
# "--protected-mode no" by default. Append it only to the commands that take
# those options, so anything else the image is asked to run, such as
# `docker run valkey echo hi`, does not get server flags tacked onto it. The
# redis-* names are the symlinks from the valkey-compat-redis package.
case "$1" in
	valkey-server | valkey-sentinel | redis-server | redis-sentinel)
		exec "$@" $VALKEY_EXTRA_FLAGS
		;;
esac

exec "$@"
