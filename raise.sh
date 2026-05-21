#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)"
TOOLS_DIR="$SCRIPT_DIR/tools/RAISE-tools"
IMAGE="raise-tools-raise-tools:latest"

usage() {
  cat <<'EOF'
Usage:
  ./raise.sh rsltc -version
  ./raise.sh rsltc path/to/file.rsl
  ./raise.sh rsltc -m path/to/file.rsl
  ./raise.sh sml path/to/file.sml
  ./raise.sh shell

Notes:
  - If the final argument is an existing file, its parent directory is mounted into the container.
  - The first run may build the Docker image from tools/RAISE-tools.
EOF
}

ensure_image() {
  if docker image inspect "$IMAGE" >/dev/null 2>&1; then
    return
  fi

  if [ ! -d "$TOOLS_DIR" ]; then
    printf 'Missing tooling directory: %s\n' "$TOOLS_DIR" >&2
    exit 1
  fi

  (
    cd "$TOOLS_DIR"
    docker compose up -d --build >/dev/null
    docker compose down >/dev/null
  )
}

if [ "$#" -eq 0 ]; then
  usage
  exit 1
fi

ensure_image

if [ "$1" = "shell" ]; then
  exec docker run --rm -it -v "$SCRIPT_DIR:/usr/src" "$IMAGE" bash
fi

args=("$@")
last_arg="${args[$#-1]}"

if [ -f "$last_arg" ]; then
  mount_dir="$(realpath "$(dirname -- "$last_arg")")"
  mounted_name="./$(basename -- "$last_arg")"
  args[$#-1]="$mounted_name"
  exec docker run --rm -v "$mount_dir:/usr/src" "$IMAGE" "${args[@]}"
fi

exec docker run --rm "$IMAGE" "${args[@]}"
