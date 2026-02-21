#!/bin/bash
RIAK_DIR="${RIAK_DIR:-${1:-$(pwd)}}"

echo "Joining nodes 2-5 to dev1..."
for i in {2..5}; do
    "$RIAK_DIR/dev/dev$i/riak/bin/riak" admin cluster join dev1@127.0.0.1
done

echo "Committing cluster plan..."
"$RIAK_DIR/dev/dev1/riak/bin/riak" admin cluster plan
"$RIAK_DIR/dev/dev1/riak/bin/riak" admin cluster commit

echo "Waiting for transfers..."
sleep 5
"$RIAK_DIR/dev/dev1/riak/bin/riak" admin transfers
"$RIAK_DIR/dev/dev1/riak/bin/riak" admin member-status
