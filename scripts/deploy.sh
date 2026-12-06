#!/usr/bin/env bash
set -euo pipefail
repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
opts=()
case "$#:${1:-}" in
    0:) ;;
    1:--dry-run) opts+=(--dry-run) ;;
    *) echo 'Usage: deploy.sh [--dry-run]' >&2; exit 1 ;;
esac
[[ -f "$repo/site/index.html" ]] || { echo 'Missing site/index.html' >&2; exit 1; }
[[ -z $(git -C "$repo" status --porcelain) ]] || { echo 'Uncommitted changes' >&2; exit 1; }
# Normalize modes using the receiving GNU rsync, including on macOS with openrsync.
rsync -rlptz --delete "${opts[@]}" --itemize-changes --chmod=D755,F644 \
    -e 'ssh -o BatchMode=yes -o ConnectTimeout=5' "$repo/site/" devops:/var/www/devops-site/ || exit 1
if [[ $# == 0 ]]; then
    curl -fsS --max-time 10 --cacert "${CA_CERT:-$HOME/devops.crt}" "${SITE_URL:-https://devops.local}/" >/dev/null || exit 1
fi
git -C "$repo" rev-parse --short HEAD
