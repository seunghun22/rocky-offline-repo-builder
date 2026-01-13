#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
collect_rpms.sh - Download RPMs (with deps) into a local folder for offline repo.

Usage:
  ./collect_rpms.sh -l packages/base.names -o out --exclude "java-1.8.0-openjdk*,java-11-openjdk*"
Options:
  -l, --list FILE        Package name list file (one per line)
  -o, --out  DIR         Output directory (default: out)
  -r, --repoid ID        Use specific enabled repo id (optional)
  --exclude PATTERNS     Comma-separated glob patterns to exclude
  --skip-installed       Skip packages already installed
  -h, --help
EOF
}

LIST=""
OUT="out"
REPOID=""
EXCLUDE=""
SKIP_INSTALLED="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -l|--list) LIST="$2"; shift 2;;
    -o|--out) OUT="$2"; shift 2;;
    -r|--repoid) REPOID="$2"; shift 2;;
    --exclude) EXCLUDE="$2"; shift 2;;
    --skip-installed) SKIP_INSTALLED="true"; shift;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown arg: $1"; usage; exit 1;;
  esac
done

[[ -n "$LIST" ]] || { echo "ERROR: --list is required"; exit 1; }
[[ -f "$LIST" ]] || { echo "ERROR: list file not found: $LIST"; exit 1; }

command -v dnf >/dev/null 2>&1 || { echo "ERROR: dnf not found"; exit 1; }
command -v repoquery >/dev/null 2>&1 || echo "WARN: repoquery not found (dnf-utils). We'll try anyway."

WORK="$OUT/work"
RPMDIR="$OUT/rpms"
mkdir -p "$WORK" "$RPMDIR"

# sanitize list: remove comments/blank lines
PKGS=$(grep -vE '^\s*#' "$LIST" | awk 'NF{print $0}')
[[ -n "${PKGS}" ]] || { echo "ERROR: No packages in list"; exit 1; }

# optionally skip installed
if [[ "$SKIP_INSTALLED" == "true" ]]; then
  echo "[i] Filtering installed packages..."
  FILTERED=""
  while read -r p; do
    if rpm -q "$p" >/dev/null 2>&1; then
      echo "  - skip installed: $p"
    else
      FILTERED+="$p"$'\n'
    fi
  done <<< "$PKGS"
  PKGS="$FILTERED"
fi

# build dnf command
DNF_OPTS=( -y )
if [[ -n "$REPOID" ]]; then
  DNF_OPTS+=( --disablerepo="*" --enablerepo="$REPOID" )
fi

echo "[i] Downloading RPMs into: $RPMDIR"
# Use dnf download with deps
if ! dnf -q "${DNF_OPTS[@]}" install 'dnf-command(download)' >/dev/null 2>&1; then
  echo "[i] Installing dnf download plugin (dnf-plugins-core)..."
  dnf -y install dnf-plugins-core
fi

# download each pkg with deps to avoid huge transaction failures
while read -r p; do
  [[ -n "$p" ]] || continue
  echo "[i] download: $p"
  dnf -y download --resolve --alldeps --destdir "$RPMDIR" $p || {
    echo "[!] Failed on: $p"
    exit 2
  }
done <<< "$PKGS"

# apply excludes
if [[ -n "$EXCLUDE" ]]; then
  echo "[i] Excluding patterns: $EXCLUDE"
  IFS=',' read -ra pats <<< "$EXCLUDE"
  for pat in "${pats[@]}"; do
    rm -f "$RPMDIR"/$pat 2>/dev/null || true
  done
fi

echo "[✓] Done. Total RPMs: $(ls -1 "$RPMDIR"/*.rpm 2>/dev/null | wc -l | tr -d ' ')"
echo "Next: ./scripts/build_repo.sh -i $RPMDIR -o $OUT/repo"

