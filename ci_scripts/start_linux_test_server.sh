#!/bin/zsh
#
# Runs the Linux test server in Apple's container, published on 127.0.0.1:2249.
# Its build asks a public resolver, because containers can't always use the
# Mac's.

set -e

NAME=sshadow-test-server
PORT=2249

# Prints a command's output only if it fails.
quietly() {
    local log=$(mktemp)
    if ! "$@" >"$log" 2>&1; then
        cat "$log"
        rm "$log"
        exit 1
    fi
    rm "$log"
}

# container 1.8's build --quiet never exits.
quietly container build --progress plain --dns 1.1.1.1 -t "$NAME" \
    -f "${0:a:h}/linux_test_server/Dockerfile" "${0:a:h}"

image=$(container image inspect "$NAME" | jq -r '.[0].configuration.descriptor.digest')
running=$(container inspect "$NAME" 2>/dev/null | jq -r '.[0] | select(.status.state == "running") | .configuration.image.descriptor.digest')
if [[ "$running" == "$image" ]]; then
    container exec "$NAME" sh -c 'rm -rf /sandboxes/*'
    echo "✅ Reusing Linux test server on port $PORT"
    exit 0
fi

container delete --force "$NAME" >/dev/null 2>&1 || true
quietly container run --detach --rm --name "$NAME" --publish "127.0.0.1:$PORT:2248" "$NAME"

retries=50
until nc -z 127.0.0.1 "$PORT" 2>/dev/null; do
    if (( retries-- == 0 )); then
        echo "❌ Linux test server didn't open port $PORT"
        container logs "$NAME"
        exit 1
    fi
    sleep 0.1
done

echo "✅ Linux test server started on port $PORT"
