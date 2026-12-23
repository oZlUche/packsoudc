#!/usr/bin/env bash
# Run from Linux after reviewing the candidate. Keep the candidate outside the project.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")" && pwd)
candidate=$(realpath -e -- "${1:?pass a candidate source file}")
engine=$(realpath -e -- "${2:?pass a standalone Godot 4.7.1 executable}")
test -f "$candidate" && test -f "$engine" && test -x "$engine" || exit 2
ulimit -c 0
ulimit -f 2048
# Only expose the three inputs, engine and system runtime. Do not mount the checkout.
timeout -k 2 15 bwrap --unshare-all --die-with-parent --new-session --clearenv \
    --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib /lib \
    --symlink usr/lib64 /lib64 --ro-bind /etc/fonts /etc/fonts \
    --ro-bind "$engine" /godot --dir /work \
    --ro-bind "$root/project.godot.txt" /work/project.godot \
    --ro-bind "$root/check.gd.txt" /work/check.gd \
    --ro-bind "$candidate" /work/candidate.gd \
    --tmpfs /tmp --dev /dev --proc /proc --chdir /work \
    --setenv HOME /tmp --setenv LANG C.UTF-8 \
    /godot --headless --path . --script res://check.gd </dev/null
