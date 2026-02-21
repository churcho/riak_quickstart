#!/bin/bash
# Stop Riak dev nodes.
#
# Usage:
#   RIAK_DIR=/path/to/riak ./04_stop.sh
#   ./04_stop.sh /path/to/riak
#
# Environment variables:
#   RIAK_DIR  - path to a Riak checkout with a built devrel
#   DEVNODES  - number of dev nodes to stop (default: 5)

RIAK_DIR="${RIAK_DIR:-${1:-$(pwd)}}"
DEVNODES="${DEVNODES:-5}"

echo "Stopping $DEVNODES dev nodes from $RIAK_DIR ..."
for i in $(seq 1 "$DEVNODES"); do
    echo -n "  dev$i: "
    "$RIAK_DIR/dev/dev$i/riak/bin/riak" stop 2>&1 && echo "" || echo ""
done

echo ""
echo "Verifying..."
sleep 2
for i in $(seq 1 "$DEVNODES"); do
    echo -n "  dev$i@127.0.0.1: "
    if "$RIAK_DIR/dev/dev$i/riak/bin/riak" ping >/dev/null 2>&1; then
        echo "still running!"
    else
        echo "stopped"
    fi
done
