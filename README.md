# riak_quickstart

Six scripts that take you from zero to a running 5-node Riak cluster. They automate what you'd otherwise do by hand: install Erlang, clone and build Riak, start nodes, join them into a cluster, test with curl, and shut it down.

## Prerequisites

- macOS (tested on Apple Silicon) or Linux
- [Homebrew](https://brew.sh/) (macOS) or equivalent package manager
- Git

Everything else (Erlang, asdf) gets installed by the first script.

## The scripts

Run them in order. Each script prints what to do next.

### `00_setup_env.sh` -- install Erlang

Installs system dependencies via Homebrew, adds the asdf Erlang plugin, and builds OTP 28.3. Takes 10-20 minutes the first time (it compiles Erlang from source).

```sh
./00_setup_env.sh
```

After this you should have `erl` on your PATH. Verify with `erl -version`.

### `01_build.sh` -- clone and build Riak

Clones the OpenRiak repo (or uses an existing checkout) and runs `make devrel` to produce a 5-node dev cluster.

```sh
# Clone and build from scratch
./01_build.sh

# Or point at an existing Riak checkout
RIAK_DIR=/path/to/riak ./01_build.sh
```

| Variable | Default | What it does |
|----------|---------|-------------|
| `RIAK_DIR` | (clone into `./riak`) | Path to an existing Riak source checkout |
| `DEVNODES` | 5 | Number of dev nodes to build |
| `RIAK_BRANCH` | openriak-4.0 | Branch to checkout when cloning |

On Apple Silicon Macs, the script automatically re-signs the ERTS binaries after building. Without this, macOS kills the unsigned binaries and you get a "Cuttlefish failed!" error.

### `02_start.sh` -- start all nodes

Starts each dev node as a background daemon and waits up to 60 seconds for all of them to respond to `ping`.

```sh
RIAK_DIR=/path/to/riak ./02_start.sh
```

The script sets `ulimit -n 65536` for the current shell. Riak needs a high file descriptor limit; each node's startup hook will warn if it's too low.

### `03_join.sh` -- form the cluster

Joins nodes 2-5 to node 1, commits the cluster plan, and prints the membership status.

```sh
RIAK_DIR=/path/to/riak ./03_join.sh
```

After this, `riak admin member-status` on any node should show all 5 nodes as `valid`.

### `04_stop.sh` -- stop all nodes

Stops every dev node and verifies they're down.

```sh
RIAK_DIR=/path/to/riak ./04_stop.sh
```

### `05_test_api.sh` -- write and read a key

Writes a value via the Riak HTTP API and reads it back. Uses port 10018 (the default Webmachine listener).

```sh
./05_test_api.sh

# Or use a different port
RIAK_HTTP_PORT=8099 ./05_test_api.sh
```

## Full walkthrough

```sh
# 1. Install Erlang (skip if you already have OTP 28)
./00_setup_env.sh

# 2. Build a 5-node dev cluster
./01_build.sh
# This creates ./riak/ with the full source and dev/dev{1..5}/

# 3. Start the nodes
RIAK_DIR=./riak ./02_start.sh

# 4. Join them into a cluster
RIAK_DIR=./riak ./03_join.sh

# 5. Test it
./05_test_api.sh

# 6. Shut it down
RIAK_DIR=./riak ./04_stop.sh
```

## What `RIAK_DIR` points at

All scripts except `00_setup_env.sh` and `05_test_api.sh` need to know where the Riak checkout lives. Set `RIAK_DIR` to the root of that checkout. The layout under it looks like:

```
$RIAK_DIR/
  dev/
    dev1/riak/bin/riak          # node 1 binary
    dev1/riak/etc/riak.conf     # node 1 config
    dev1/riak/data/             # node 1 data
    dev1/riak/log/              # node 1 logs
    dev2/ ... dev5/             # same structure for other nodes
  rel/                          # release templates
  rebar.config                  # build config
```

Each dev node is an independent Riak release. They bind to different ports so all 5 can run on the same machine. The main binaries under each node's `bin/` are:

| Binary | What it does |
|--------|-------------|
| `riak` | Start, stop, ping, console, remote shell |
| `riak admin` | Cluster ops: join, leave, status, bucket-types, security |
| `riak-debug` | Collect diagnostics into a tar.gz |
| `riak-repl` | Multi-datacenter replication management |
| `riak-chkconfig` | Validate the cuttlefish config |

## Troubleshooting

**"Cuttlefish failed!" on macOS Apple Silicon**
The ERTS binaries lost their code signature during `make devrel`. Re-sign them:
```sh
for d in $RIAK_DIR/dev/dev*/riak/erts-*/bin/*; do
    file "$d" | grep -q Mach-O && codesign -fs - "$d" 2>/dev/null
done
```

**"Node is not running" when joining**
Nodes take 15-30 seconds to fully boot. Run `02_start.sh` and wait for all 5 to show "pong" before running `03_join.sh`.

**File descriptor warnings**
Riak wants at least 65536 open files. `02_start.sh` tries `ulimit -n 65536` but your system may cap it lower. On macOS, `launchctl limit maxfiles` shows the system limit.
