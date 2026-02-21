#!/bin/bash
RIAK_HTTP_PORT=${RIAK_HTTP_PORT:-10018}

echo "Writing data..."
curl -v -XPUT "http://127.0.0.1:${RIAK_HTTP_PORT}/types/default/buckets/test/keys/hello" \
  -H "Content-Type: text/plain" -d "OpenRiak 4.0 Rocks"

echo -e "\n\nReading data..."
curl -v "http://127.0.0.1:${RIAK_HTTP_PORT}/types/default/buckets/test/keys/hello"
echo -e "\n"
