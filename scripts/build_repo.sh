#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
build_repo.sh - Create offline yum/dnf repo from a directory of RPMs

Usage:
  ./build_repo.sh -i out/rpms -o out/repo
Options:
  -i, --input DIR    Input dir containing *.rpm
  -o, --out   DIR    Output repo dir (default: out/repo)
  -h, --help
EOF
}

IN=""
OUT="out/repo"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -i|--input) IN="$2"; shift 2;;
    -o|--out) OUT="$2"; shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown arg: $1"; usage; exit 1;;
  esac
done

[[ -n "$IN" ]] || { echo "ERROR: --input is required"; exit 1; }
[[ -d "$IN" ]] || { echo "ERROR: input dir not found: $IN"; exit 1; }

mkdir -p "$OUT"
shopt -s nullglob
RPMs=("$IN"/*.rpm)
[[ ${#RPMs[@]} -gt 0 ]] || { echo "ERROR: no rpm files in $IN"; exit 1; }

# Copy RPMs
echo "[i] Copying RPMs to repo dir..."
cp -n "$IN"/*.rpm "$OUT"/

# Ensure createrepo_c
if ! command -v createrepo_c >/dev/null 2>&1; then
  echo "[i] Installing createrepo_c..."
  dnf -y install createrepo_c
fi

echo "[i] Building repodata..."
createrepo_c --update "$OUT" >/dev/null

echo "[✓] Repo built: $OUT"
echo "RPM count: $(ls -1 "$OUT"/*.rpm 2>/dev/null | wc -l | tr -d ' ')"
echo "Repodata:  $(ls -1 "$OUT"/repodata/* 2>/dev/null | wc -l | tr -d ' ') files"

