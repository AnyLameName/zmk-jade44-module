#!/usr/bin/env bash
set -euo pipefail

# --- Configuration ---
ZMK_DIR="$HOME/src/zmk"
VENV_WEST="$ZMK_DIR/.venv/bin/west" # Adjust if your .venv is in ~/src/.venv
BOARD="nice_nano//zmk"
DISPLAY_SHIELD="nice_view_jade44"
EXTRA_MODULES="$HOME/src/zmk-jade44-module;$HOME/src/nice-view-jade44"
MOUNT_POINT="/run/media/$USER/NICENANO"

# --- Defaults ---
TARGET="left"
PRISTINE=""
FLASH=false

usage() {
    echo "Usage: $(basename "$0") [left|right|both] [-p|--pristine] [-f|--flash]"
    exit 1
}

# --- Parse Arguments ---
while [[ $# -gt 0 ]]; do
    case "$1" in
        left|right|both)
            TARGET="$1"
            shift
            ;;
        -p|--pristine)
            PRISTINE="-p"
            shift
            ;;
        -f|--flash)
            FLASH=true
            shift
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo "Unknown option: $1"
            usage
            ;;
    esac
done

# Fallback to PATH west if VENV_WEST isn't at that exact path
WEST_BIN="${VENV_WEST}"
[[ ! -x "$WEST_BIN" ]] && WEST_BIN="west"

build_half() {
    local half="$1"
    local build_dir="$ZMK_DIR/app/build/$half"
    local uf2_file="$build_dir/zephyr/zmk.uf2"

    echo "==> Building $half half..."
    cd "$ZMK_DIR"

    # Force pristine only if requested or if build directory doesn't exist yet
    if [[ -n "$PRISTINE" || ! -d "$build_dir" ]]; then
        "$WEST_BIN" build -p -s "app" -d "$build_dir" -b "$BOARD" -- \
            -DSHIELD="jade44_${half} nice_view_adapter ${DISPLAY_SHIELD}" \
            -DZMK_EXTRA_MODULES="$EXTRA_MODULES"
    else
        "$WEST_BIN" build -s "app" -d "$build_dir"
    fi

    echo "==> Done: $uf2_file"

    if [[ "$FLASH" == true ]]; then
        echo "==> Waiting for NICENANO drive at $MOUNT_POINT (double-tap reset)..."
        while [[ ! -d "$MOUNT_POINT" ]]; do
            sleep 0.5
        done
        cp "$uf2_file" "$MOUNT_POINT/"
        echo "==> Flashed $half half!"
    fi
}

if [[ "$TARGET" == "both" ]]; then
    build_half "left"
    build_half "right"
else
    build_half "$TARGET"
fi
