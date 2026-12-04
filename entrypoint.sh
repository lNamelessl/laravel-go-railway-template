#!/bin/sh
# Entrypoint of the Laravel for Go Railway starter.
#
#   entrypoint.sh web        wait for Postgres, run the migrations, then serve
#   entrypoint.sh worker     wait for Postgres and the migrations, then run the queue worker
#   entrypoint.sh scheduler  wait for Postgres and the migrations, then run the scheduler
#   entrypoint.sh COMMAND    wait for Postgres, then run COMMAND
#
# Arguments after the role are passed on to the command that runs.
#
# Railway passes the port to listen on as PORT. Laravel for Go reads SERVER_HOST
# and SERVER_PORT instead, so the port is copied across here.
set -eu

cd /app

ROLE="${1:-web}"
export SERVER_HOST="${SERVER_HOST:-0.0.0.0}"
export SERVER_PORT="${PORT:-8000}"

# --- Hand a mounted volume to the app user -----------------------------------
# A fresh Railway volume is owned by root, and it hides the image's storage/
# directory. When the container starts as root, give that directory to the app
# user and recreate the folders the framework writes to, then continue as that
# user. Without a volume these steps change nothing.
if [ "$(id -u)" = "0" ]; then
    mkdir -p storage/app/private storage/app/public storage/framework/sessions storage/logs
    chown -R app:app storage
    exec su-exec app "$0" "$@"
fi

# --- Wait for Postgres --------------------------------------------------------
# A fresh deployment starts Postgres at the same moment as the application, and
# the database takes a while to accept connections. migrate:status connects and
# exits 0 as soon as it can, so it is the readiness probe. timeout caps each try
# in case the connection hangs instead of being refused.
DB_WAIT_SECONDS="${DB_WAIT_SECONDS:-240}"

wait_for_database() {
    deadline=$(( $(date +%s) + DB_WAIT_SECONDS ))
    shown=0

    while :; do
        if output=$(timeout 10 ./app migrate:status 2>&1); then
            if [ "$shown" = 1 ]; then
                echo "Postgres is ready."
            fi
            return 0
        fi

        if [ "$shown" = 0 ]; then
            if [ -n "$output" ]; then
                echo "Postgres is not accepting connections yet: $output"
            else
                # timeout stopped the probe before it could answer.
                echo "Postgres is not accepting connections yet: the connection attempt timed out."
            fi
            echo "Waiting up to ${DB_WAIT_SECONDS} seconds for it to come up..."
            shown=1
        fi

        if [ "$(date +%s)" -ge "$deadline" ]; then
            echo "ERROR: Postgres did not accept connections within ${DB_WAIT_SECONDS} seconds." >&2
            echo "Next action: open the Variables tab of this service and check DATABASE_URL." >&2
            echo "It must be the DATABASE_URL of this project's Postgres service." >&2
            return 1
        fi

        sleep 2
    done
}

# --- Wait for the migrations --------------------------------------------------
# Only the web role runs the migrations. The worker and the scheduler start once
# none are pending, so they never read tables that do not exist yet.
wait_for_migrations() {
    deadline=$(( $(date +%s) + DB_WAIT_SECONDS ))
    shown=0

    while timeout 10 ./app migrate:status 2>/dev/null | grep -q pending; do
        if [ "$shown" = 0 ]; then
            echo "Waiting for the web service to run the migrations..."
            shown=1
        fi

        if [ "$(date +%s)" -ge "$deadline" ]; then
            echo "ERROR: migrations are still pending after ${DB_WAIT_SECONDS} seconds." >&2
            echo "Next action: read the deploy log of this project's web service, which runs them at startup." >&2
            return 1
        fi

        sleep 2
    done
}

wait_for_database

# Anything after the role is passed on to the command, such as
# "entrypoint.sh worker --concurrency=4".
if [ "$#" -gt 0 ]; then
    shift
fi

case "$ROLE" in
    web)
        ./app migrate --force
        exec ./app "$@"
        ;;
    worker)
        wait_for_migrations
        exec ./app queue:work "$@"
        ;;
    scheduler)
        wait_for_migrations
        exec ./app schedule:work "$@"
        ;;
    *)
        exec "$@"
        ;;
esac
