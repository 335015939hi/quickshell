#!/usr/bin/env bash
set -euo pipefail

shell_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
shader_dir="$shell_dir/shaders/wallpaper"
qsb="${QSB:-qsb}"

if ! command -v "$qsb" >/dev/null 2>&1; then
    printf 'qsb not found: %s\n' "$qsb" >&2
    exit 1
fi

qsb_path="$(command -v "$qsb")"
tmp_dir="$(mktemp -d)"
trap 'rm -rf -- "$tmp_dir"' EXIT

shopt -s nullglob
sources=("$shader_dir"/*.frag)
if (("${#sources[@]}" == 0)); then
    printf 'No wallpaper shaders found in %s\n' "$shader_dir" >&2
    exit 1
fi

failed=0
for source in "${sources[@]}"; do
    name="$(basename -- "$source")"
    output="$tmp_dir/$name.qsb"

    if "$qsb_path" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$output" "$source"; then
        printf '[OK] %s\n' "$name"
    else
        printf '[FAIL] %s\n' "$name" >&2
        failed=1
    fi
done

if ((failed)); then
    exit 1
fi

printf 'Validated %d wallpaper shaders.\n' "${#sources[@]}"
