#!/usr/bin/env bash

set -euo pipefail

CONTAINER_NAME="mcpjungle-server"
DROP_DIR="/tmp"

if ! docker ps --format 'table {{.Names}}' | grep $CONTAINER_NAME &>/dev/null; then
    echo "MCP Jungle not running"
    exit 1
fi

parsed_args=""
while [[ $# -gt 0 ]]; do
    # Detect if the arg is a path, copy and normalize
    if [[ "$1" == .* ]]; then
        docker cp $1 $CONTAINER_NAME:$DROP_DIR/$(basename ${1})
        parsed_args="${parsed_args} ./$(basename ${1})"
    elif [[ "$1" == /* ]]; then
        docker cp $1 $CONTAINER_NAME:$DROP_DIR/$(basename ${1})
        parsed_args="${parsed_args} ./$(basename ${1})"
    else
        parsed_args="${parsed_args} ${1}"
    fi
    shift
done

exec docker exec \
    -it \
    --workdir $DROP_DIR \
    $CONTAINER_NAME \
    "/mcpjungle" $parsed_args
