#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
verify_repo.sh - Verify offline repo by performing install test using ONLY local repo.

Usage:
  sudo ./verify_repo.sh -r /path/to/repo -l packages/base.names
Options:
  -r, --repo DIR      Local repo directory (contains repodata/)
  -l, --list FILE     Package list to verify (one per line)
  --apply             Actually install packages (default: simulate test transaction)
  --exclude PATTERNS  Comma-separated glob patterns to exclude from list
  -h, --help
USAGE
}

REPO=""
LIST=""
APPLY="false"
EXCLUDE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--repo) REPO="$2"; shift 2;;
    -l|--list) LIST="$2"; shift 2;;
    --apply) APPLY="true"; shift;;
    --exclude) EXCLUDE="$2"; shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown arg: $1"; usage; exit 1;;
  esac
done

[[ -n "$REPO" && -d "$REPO" ]] || { echo "ERROR: repo dir invalid"; exit 1; }
[[ -d "$REPO/repodata" ]] || { echo "ERROR: repodata not found in $REPO"; exit 1; }
[[ -n "$LIST" && -f "$LIST" ]] || { echo "ERROR: list file invalid"; exit 1; }

command -v dnf >/dev/null 2>&1 || { echo "ERROR: dnf not found"; exit 1; }

TMPREPO="/etc/yum.repos.d/offline-local.repo"
cleanup() { rm -f "$TMPREPO"; }
trap cleanup EXIT

cat > "$TMPREPO" <<EOF2
[offline-local]
name=offline-local
baseurl=file://$REPO
enabled=1
gpgcheck=0
metadata_expire=0
EOF2

PKGS=$(grep -vE '^\s*#' "$LIST" | awk 'NF{print $0}')
if [[ -n "$EXCLUDE" ]]; then
  IFS=',' read -ra pats <<< "$EXCLUDE"
  for pat in "${pats[@]}"; do
    PKGS=$(echo "$PKGS" | grep -vE "^${pat//\*/.*}$" || true)
  done
fi
[[ -n "$PKGS" ]] || { echo "ERROR: No packages to verify"; exit 1; }

DNF=( dnf -y --disablerepo="*" --enablerepo="offline-local" )
if [[ "$APPLY" != "true" ]]; then
  # Real dry-run: test transaction only, no install
  DNF+=( --setopt=tsflags=test )
  echo "[i] Simulation mode: tsflags=test (no packages will be installed). Use --apply to install."
else
  echo "[i] APPLY mode: packages WILL be installed."
fi

echo "[i] Cleaning cache..."
dnf clean all >/dev/null 2>&1 || true

LOG="/tmp/offline-verify.log"
: > "$LOG"

echo "[i] Verifying install transaction from local repo only..."
while read -r p; do
  [[ -n "$p" ]] || continue
  echo " - check: $p"
  if ! "${DNF[@]}" install "$p" >>"$LOG" 2>&1; then
    echo
    echo "[!] Failed on: $p"
    echo "[!] Last 60 lines of log: $LOG"
    tail -n 60 "$LOG"
    exit 2
  fi
done <<< "$PKGS"

echo "[✓] Verification done. Local repo is installable for given list."
echo "[i] Log saved: $LOG"
