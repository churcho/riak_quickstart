#!/bin/bash
set -e

# Build a Riak devrel from an existing checkout or a fresh clone.
#
# Usage:
#   RIAK_DIR=/path/to/riak ./01_build.sh          # build existing checkout
#   ./01_build.sh /path/to/riak                    # same, positional arg
#   ./01_build.sh                                  # clone + build (legacy)
#
# Environment variables:
#   RIAK_DIR   - path to an existing Riak checkout (skip clone)
#   DEVNODES   - number of dev nodes to build (default: 5)
#   RIAK_BRANCH - branch to checkout when cloning (default: openriak-4.0)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RIAK_DIR="${RIAK_DIR:-${1:-}}"
DEVNODES="${DEVNODES:-5}"
RIAK_BRANCH="${RIAK_BRANCH:-openriak-4.0}"

# ── Resolve RIAK_DIR ─────────────────────────────────────────────
if [ -z "$RIAK_DIR" ]; then
    # No path given — fall back to cloning into ./riak
    echo "=== Phase 1: Checking/Cloning Repo ==="
    if [ -d "$SCRIPT_DIR/riak" ]; then
        echo "Updating existing repo..."
        cd "$SCRIPT_DIR/riak" && git fetch && cd "$SCRIPT_DIR"
    else
        git clone https://github.com/OpenRiak/riak.git "$SCRIPT_DIR/riak"
    fi
    RIAK_DIR="$SCRIPT_DIR/riak"

    echo "=== Phase 2: Checkout Branch $RIAK_BRANCH ==="
    cd "$RIAK_DIR"
    git checkout "$RIAK_BRANCH"
else
    # Existing checkout provided — validate it
    if [ ! -f "$RIAK_DIR/rebar.config" ]; then
        echo "ERROR: $RIAK_DIR does not look like a Riak checkout (no rebar.config)."
        exit 1
    fi
    echo "=== Using existing Riak checkout: $RIAK_DIR ==="
    cd "$RIAK_DIR"
fi

# ── Build ─────────────────────────────────────────────────────────
echo "=== Building Dev Release (DEVNODES=$DEVNODES) ==="
make devclean
make devrel DEVNODES="$DEVNODES"

# ── macOS Apple Silicon: re-sign ERTS binaries ────────────────────
# relx copies ERTS binaries during devrel which invalidates their
# ad-hoc code signatures. macOS on Apple Silicon kills unsigned
# binaries with SIGKILL (exit 137). Re-signing fixes this.
if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "arm64" ]; then
    echo "=== Re-signing ERTS binaries (macOS Apple Silicon) ==="
    # Use the Makefile target if available, otherwise sign manually
    if make -n codesign-macos >/dev/null 2>&1; then
        make codesign-macos
    else
        find dev -type f -perm +111 | while read -r f; do
            if file "$f" | grep -q "Mach-O"; then
                codesign -fs - "$f" 2>/dev/null || true
            fi
        done
        echo "Re-signed all Mach-O binaries under dev/"
    fi
fi

echo ""
echo "=== Build complete ==="
echo "  RIAK_DIR=$RIAK_DIR"
echo "  DEVNODES=$DEVNODES"
echo ""
echo "Next steps:"
echo "  RIAK_DIR=$RIAK_DIR ./02_start.sh"
echo "  RIAK_DIR=$RIAK_DIR ./03_join.sh"
