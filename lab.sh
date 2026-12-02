#!/bin/sh
# One entry point for ARM Lab on macOS, Linux and Windows (Git Bash / WSL).
# Uses Docker by default; uses local tools instead if they are all installed
# and ARM_LAB_DOCKER is not set to 1.
set -e
cd "$(dirname "$0")"

usage() {
    cat <<'USAGE'
Usage: ./lab.sh <command> [lab]

  test          check the setup: build and run labs/hello.s, compare the result
  run <lab>     build labs/<lab>.s and start it in QEMU (default: hello)
  build <lab>   assemble and link only; the ELF goes to build/<lab>.elf
  all           build every lab and report which ones fail
  list          list the labs in labs/
  clean         delete build/
  shell         open a shell with the toolchain (Docker only)
  rebuild       rebuild the Docker image (after the Dockerfile changes)

In QEMU, type `info registers` or `xp /4wx 0x20000000`, then `quit`.
USAGE
}

cmd=${1:-}
lab=${2:-}
case "$cmd" in
    run|build) make_args="$cmd${lab:+ LAB=$lab}" ;;
    all|list|clean|test) make_args="$cmd" ;;
    shell|rebuild) make_args="" ;;
    ""|-h|--help|help) usage; exit 0 ;;
    *) echo "Unknown command: $cmd" >&2; usage >&2; exit 2 ;;
esac

have_native() {
    for tool in make python3 arm-none-eabi-as arm-none-eabi-ld qemu-system-arm; do
        command -v "$tool" >/dev/null 2>&1 || return 1
    done
}

if [ "${ARM_LAB_DOCKER:-}" != 1 ] && [ -n "$make_args" ] && have_native; then
    # shellcheck disable=SC2086
    exec make $make_args
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "Docker is not installed. See README.md, step 1." >&2
    exit 1
fi
if ! docker info >/dev/null 2>&1; then
    echo "Docker is installed but not running. Start Docker Desktop (or the docker service) and try again." >&2
    exit 1
fi

# Git Bash on Windows rewrites /paths in arguments; stop it.
export MSYS_NO_PATHCONV=1

# On Linux, run as the current user so files in build/ are not owned by root.
user_args=""
if [ "$(uname -s)" = Linux ]; then
    user_args="--user $(id -u):$(id -g)"
fi

if [ "$cmd" = rebuild ]; then
    exec docker compose build --pull
fi

tty_args=""
[ -t 0 ] && [ -t 1 ] || tty_args="-T"

if [ "$cmd" = shell ]; then
    # shellcheck disable=SC2086
    exec docker compose --progress quiet run --rm $tty_args $user_args lab bash
fi
# shellcheck disable=SC2086
exec docker compose --progress quiet run --rm $tty_args $user_args lab make $make_args
