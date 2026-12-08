#!/usr/bin/env bash
# Maps Railway onto Immich: checks the setup, seeds the first administrator on a private
# port, then starts Immich on $PORT with its setup endpoints off.
set -u
PORT="${PORT:-2283}"
BIN=/usr/src/app/server/bin

notice() {
	echo "NOTICE: $1" >&2
	export NOTICE_REASON="$1"
	exec node /usr/src/app/railway-notice.js
}

# 1. Memory. Immich runs its API and its job workers as two Node.js processes: about 0.8 GB
# at rest, and 1.1-1.4 GB while making thumbnails for an upload. At a 1 GB limit (Trial) it was
# OOM-killed during the first upload burst (tested 2026-12-08), so below the floor it shows a
# page instead of restarting in a loop. MEMORY_CHECK=false skips the check.
FLOOR_MB="${MEMORY_FLOOR_MB:-1500}"
if [ "${MEMORY_CHECK:-true}" != false ] && [ -r /sys/fs/cgroup/memory.max ]; then
	max=$(cat /sys/fs/cgroup/memory.max)
	if [ "$max" != max ] && [ "$max" -lt $((FLOOR_MB * 1024 * 1024)) ]; then
		notice "This service has $((max / 1024 / 1024)) MB of memory; Immich needs about 1.5 GB to make thumbnails without being killed, which takes the Hobby plan or above. Raise the memory limit in the service's Settings, or set MEMORY_CHECK=false to try anyway."
	fi
fi

# 2. The photo library must be on a volume, or every redeploy deletes it.
if ! mountpoint -q /data; then
	notice "No volume is mounted at /data, so photos would be lost at the next redeploy. Attach a volume to the Immich service at /data."
fi

# 3. Database and Redis wiring.
[ -n "${DB_URL:-}" ] || notice "DB_URL is empty: Immich has no database. Set it to the Postgres service's connection string."
[ -n "${REDIS_HOSTNAME:-}" ] || notice "REDIS_HOSTNAME is empty: Immich has no Redis. Point it at the Valkey service."
# ioredis looks up IPv4 only by default; Railway's private network may be IPv6-only.
redis_json=$(printf '{"host":"%s","port":%s,"family":0%s}' "$REDIS_HOSTNAME" "${REDIS_PORT:-6379}" \
	"${REDIS_PASSWORD:+,\"password\":\"$REDIS_PASSWORD\"}")
export REDIS_URL="ioredis://$(printf %s "$redis_json" | base64 -w0)"

echo "railway: waiting for the database"
for i in $(seq 1 150); do
	err=$(psql "$DB_URL" -qtAc 'select 1' 2>&1 >/dev/null) && break
	case "$err" in
		*"password authentication failed"*|*"does not exist"*)
			notice "The database refused the connection: ${err#*FATAL:  }. Check DB_URL against the Postgres service's variables (its password is set on its first boot and must not change)." ;;
	esac
	[ "$i" = 150 ] && notice "The database did not answer for 12 minutes (${err:-no error}). Check that the Postgres service is running and that DB_URL points at it."
	sleep 5
done

echo "railway: waiting for Valkey"
for i in $(seq 1 60); do
	(exec 3<>"/dev/tcp/$REDIS_HOSTNAME/${REDIS_PORT:-6379}") 2>/dev/null && break
	[ "$i" = 60 ] && notice "Valkey at $REDIS_HOSTNAME:${REDIS_PORT:-6379} did not answer for 5 minutes. Check that the Valkey service is running and that REDIS_HOSTNAME points at it."
	sleep 5
done

admins=$(psql "$DB_URL" -qtAc 'select count(*) from "user" where "isAdmin" and "deletedAt" is null' 2>/dev/null || echo 0)
if [ "${admins:-0}" = 0 ]; then
	# The first administrator, checked only while there is none: editing these later has no effect.
	ADMIN_EMAIL="${IMMICH_ADMIN_EMAIL:-}"
	ADMIN_PASSWORD="${IMMICH_ADMIN_PASSWORD:-}"
	case "$ADMIN_EMAIL" in
		*@*.*) ;;
		*) notice "IMMICH_ADMIN_EMAIL ('$ADMIN_EMAIL') is not an email address. Set it to the administrator's email." ;;
	esac
	if [ ${#ADMIN_PASSWORD} -lt 12 ]; then
		notice "IMMICH_ADMIN_PASSWORD is shorter than 12 characters. Set a longer one (it is only used to create the first administrator)."
	fi
	echo "railway: no administrator yet; starting Immich on a private port to create one (first boot migrates the database)"
	IMMICH_HOST=127.0.0.1 IMMICH_PORT=2284 IMMICH_ALLOW_SETUP=true setsid "$BIN/start.sh" &
	seed=$!
	up=
	for i in $(seq 1 180); do
		if curl -fsS -m 2 http://127.0.0.1:2284/api/server/ping >/dev/null 2>&1; then up=1; break; fi
		kill -0 "$seed" 2>/dev/null || break
		sleep 5
	done
	if [ -n "$up" ]; then
		body=$(node -e 'console.log(JSON.stringify({email: process.env.IMMICH_ADMIN_EMAIL, password: process.env.IMMICH_ADMIN_PASSWORD, name: process.env.IMMICH_ADMIN_NAME || "Admin"}))')
		out=$(curl -sS -m 30 -o /tmp/signup.json -w '%{http_code}' -H 'content-type: application/json' \
			-d "$body" http://127.0.0.1:2284/api/auth/admin-sign-up 2>&1)
	fi
	kill -TERM -- -"$seed" 2>/dev/null; wait "$seed" 2>/dev/null
	if [ -z "$up" ]; then
		notice "Immich did not start while creating the administrator. Read this service's deploy logs."
	elif [ "${out:-}" != 201 ] && [ "$(psql "$DB_URL" -qtAc 'select count(*) from "user" where "isAdmin" and "deletedAt" is null' 2>/dev/null)" = 0 ]; then
		notice "Creating the administrator failed (HTTP ${out:-none}): $(head -c 300 /tmp/signup.json 2>/dev/null)"
	fi
	[ "${out:-}" = 201 ] && echo "railway: administrator $ADMIN_EMAIL created" || echo "railway: an administrator already exists"
fi

# No one else can become administrator from here on, admin or not.
export IMMICH_ALLOW_SETUP=false IMMICH_HOST=:: IMMICH_PORT="$PORT"
exec "$BIN/start.sh"
