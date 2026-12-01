#!/bin/bash
# Runs harbor against the real servers: restarts services, migrates and dumps databases.
# Not part of `swift test`, run it on purpose: ./Tests/integration.sh
set -e
cd "$(dirname "$0")/.."

tmp="$(mktemp -d)"

run() {
    printf '\e[30;46m %s \e[0m\n' "$*"
    "$@" > "$tmp/output" 2>&1 || { cat "$tmp/output"; printf '\e[30;41m failed \e[0m\n'; exit 1; }
    tr '\r' '\n' < "$tmp/output" | sed $'s/\e\[[0-9;?]*[A-Za-z]//g' | grep -v -e '^Connection to' -e '^ *$' | uniq | head -n 5
    echo
}

harbor() {
    "$harbor_bin" "$@"
}

prints_literal_argument() {
    harbor exec vps hapier_app echo '$HOSTNAME' | tr -d '\r' | grep -xF '$HOSTNAME'
}

dump_is_valid() {
    pg_restore -f - "$tmp/hapier.dump" | grep -m 1 "PostgreSQL database dump"
}

run swift build
harbor_bin="$(swift build --show-bin-path)/harbor"

# swarm
run harbor stats vps --no-stream
run harbor logs vps hapier_app --no-stream
run harbor exec vps hapier_app rails db:migrate
run harbor exec vps hapier_app sh -c "grep jemalloc /proc/1/maps"
run prints_literal_argument
run harbor reload vps ota_app
run harbor db-backup vps hapier_db "$tmp/hapier.dump"
run dump_is_valid

# k3s
run harbor stats nas --no-stream
run harbor logs nas ix-plex --no-stream
run harbor exec nas ix-plex "echo test"
run harbor reload nas ix-sane

printf '\e[30;42m all good \e[0m\n'
