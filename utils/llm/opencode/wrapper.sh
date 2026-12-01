#!/usr/bin/env bash

set -euo pipefail

# Try to trace back and find the folder the launcher is linked from
LAUNCHER="${BASH_SOURCE[0]}"
while [ -h "${LAUNCHER}" ]; do DIR=$( cd -P "$( dirname "${LAUNCHER}" )" &>/dev/null && pwd )
    LAUNCHER=$(readlink "${LAUNCHER}")
    [[ "${LAUNCHER}" != /* ]] && LAUNCHER="${DIR}/${LAUNCHER}"
done
APP_DIR=$( cd -P "$( dirname "${LAUNCHER}" )" &>/dev/null && pwd )

NAME=opencode
IMAGE=local/$NAME:$(sha256sum $APP_DIR/Dockerfile | sha256sum | awk '{ print $1 }')
CONFIG_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/$NAME
DEFAULT_CONFIG_DIR=$CONFIG_DIR
DEFAULT_DATA_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/$NAME
DOCKER_MOUNT_FLAGS=()
GIT_DIR=$HOME/src
# This is a manually maintained file of the repos to mount RO for code referencing
REFS_FILE=${XDG_CONFIG_HOME:-$HOME/.config}/agents/refs

if RUN_DIR=$(git rev-parse --show-toplevel 2>/dev/null); then
  cd "$RUN_DIR"
else
  echo "Not inside a git repository" >&2
  RUN_DIR=$( pwd )
fi
MOUNT_DIR=$( echo $RUN_DIR | md5sum - | cut -d' ' -f1)
# Use the llm network if it's available
DOCKER_NETWORK=bridge
if docker network ls --format 'table {{.Name}}' | grep "llm" &>/dev/null; then
    DOCKER_NETWORK=llm
fi

msg() {
    echo "$*"
}

build() {
    msg "Building a new container image..."
    # Determine CPU architecture
    CL_ARCH=""
    CO_ARCH=""
    TF_ARCH=""
    case $(uname -m) in
        aarch64|arm64)
            ARCH=arm64 ;;
        x86_64|amd64)
            ARCH=x64 ;;
        *)
            echo "Unhandled CPU architecture: $(uname -m)"
            exit 1 ;;
    esac

    GID=$(id -g)
    export DOCKER_BUILDKIT=1
    cd $APP_DIR
    if ! docker build \
        --force-rm \
        --build-arg UID=${UID} \
        --build-arg GID=${GID} \
        --build-arg ARCHITECTURE=${ARCH} \
        --tag "${IMAGE}" . ; then
        msg "Image build failed"
        exit 1
    fi
    cd $RUN_DIR
}

PARSED_ARGS=""
MODE="w"
FORCE_BUILD=0
GIT_BASE="HEAD"
TASK_NAME=""
while [[ $# -gt 0 ]]; do
  case $1 in
      --read-only|--read|-r)
          MODE="r"
          shift
          ;;
      --write|-w)
          MODE="w"
          shift
          ;;
      --rebuild)
          FORCE_BUILD=1
          shift
          ;;
      --name)
          shift
          TASK_NAME="${1}"
          shift
          ;;
      --refs)
          shift
          if [[ -f "$REFS_FILE" ]]; then
              for ref in $(cat $REFS_FILE); do
                  DOCKER_MOUNT_FLAGS+=(
                      --volume $GIT_DIR/$ref:/code/$ref:ro
                  )
              done
          else
              echo "No refs file to use at: $REFS_FILE..."
          fi
          ;;
      *)
          if [[ -z "${PARSED_ARGS}" ]]; then
              PARSED_ARGS="${1}"
          else
              PARSED_ARGS="${PARSED_ARGS} ${1}"
          fi
          shift
          ;;
  esac
done

# There is no image for this current tag, based on the Dockerfile checksum
if [[ -z "$(docker images --quiet $IMAGE)" ]]; then
    build
elif [[ "$FORCE_BUILD" == "1" ]]; then
    build
fi

# If run with the read-only flag, mount all files as read-only
MOUNT_SUFFIX=""
if [[ "${MODE}" == "r" ]]; then
    MOUNT_SUFFIX=":ro"
fi
if [[ -d $CONFIG_DIR ]]; then
    # Because the skills folder is a symlink to the configs, we just mount it
    # directly from here
    DOCKER_MOUNT_FLAGS+=(
        --volume $DEFAULT_CONFIG_DIR:/config/opencode/config
        --volume $DEFAULT_DATA_DIR:/config/opencode/data
    )
fi

if [[ -z "${TASK_NAME}" ]]; then
    TASK_NAME="$$"
elif [[ -z "${PARSED_ARGS}" ]]; then
    # `--session` continues the session with this ID or creates it if missing.
    # IDs must start with `ses`, and are global, so qualify with the repo mount
    # dir to avoid name collisions across repos.
    PARSED_ARGS="--session ses_${MOUNT_DIR}_${TASK_NAME//[^A-Za-z0-9_-]/-}"
fi

msg "Launching..."
exec docker run \
    --rm \
    --interactive \
    --tty \
    --name $NAME-$TASK_NAME \
    --hostname $NAME \
    --network $DOCKER_NETWORK \
    --env TASK_NAME="$TASK_NAME" \
    --env GIT_BASE="$GIT_BASE" \
    "${DOCKER_MOUNT_FLAGS[@]}" \
    --volume ${RUN_DIR}:/code/$MOUNT_DIR$MOUNT_SUFFIX \
    --workdir /code/$MOUNT_DIR \
    $IMAGE \
    /usr/local/bin/opencode $PARSED_ARGS
