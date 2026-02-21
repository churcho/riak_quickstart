#!/bin/bash
# Start Riak dev nodes.
#
# Usage:
#   RIAK_DIR=/path/to/riak ./02_start.sh
#   ./02_start.sh /path/to/riak
#
# Environment variables:
#   RIAK_DIR  - path to a Riak checkout with a built devrel
#   DEVNODES  - number of dev nodes to start (default: 5)

# Increase file descriptor limit — Riak needs at least 65536.
# Silently ignore if the shell doesn't allow it (the check_ulimit
# hook in each node will warn at startup if the limit is too low).
ulimit -n 65536 2>/dev/null || true

RIAK_DIR="${RIAK_DIR:-${1:-$(pwd)}}"
DEVNODES="${DEVNODES:-5}"

if [ ! -d "$RIAK_DIR/dev/dev1" ]; then
    echo "ERROR: $RIAK_DIR/dev/dev1 not found. Run 01_build.sh first."
    exit 1
fi

echo "Starting $DEVNODES dev nodes from $RIAK_DIR ..."
for i in $(seq 1 "$DEVNODES"); do
    echo -n "  dev$i: "
    "$RIAK_DIR/dev/dev$i/riak/bin/riak" daemon && echo "daemon started" || echo "failed"
done

# Riak nodes take 15-30s to fully boot (ring initialization,
# wait_for_process hooks, vnode startup). Poll until all respond
# or timeout after 60 seconds.
echo ""
echo "Waiting for nodes to boot (up to 60s) ..."
TIMEOUT=60
ELAPSED=0
INTERVAL=5

while [ $ELAPSED -lt $TIMEOUT ]; do
    sleep $INTERVAL
    ELAPSED=$((ELAPSED + INTERVAL))
    READY=0
    for i in $(seq 1 "$DEVNODES"); do
        if "$RIAK_DIR/dev/dev$i/riak/bin/riak" ping >/dev/null 2>&1; then
            READY=$((READY + 1))
        fi
    done
    echo "  ${ELAPSED}s: $READY/$DEVNODES nodes responding"
    if [ "$READY" -eq "$DEVNODES" ]; then
        break
    fi
done

echo ""
echo "Final status:"
for i in $(seq 1 "$DEVNODES"); do
    echo -n "  dev$i@127.0.0.1: "
    "$RIAK_DIR/dev/dev$i/riak/bin/riak" ping 2>&1
done
