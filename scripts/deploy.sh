#!/usr/bin/env bash
set -euo pipefail
repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
case "$#:${1:-}" in
    0:) ;;
    1:--dry-run) ;;
    *) echo 'Usage: deploy.sh [--dry-run]' >&2; exit 1 ;;
esac
[[ -f "$repo/site/index.html" ]] || { echo 'Missing site/index.html' >&2; exit 1; }
[[ -z $(git -C "$repo" status --porcelain) ]] || { echo 'Uncommitted changes' >&2; exit 1; }
# Normalize permissions on the destination.
rsync -rlptz --delete "$@" --itemize-changes --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r \
    -e 'ssh -o BatchMode=yes -o ConnectTimeout=5' "$repo/site/" devops:/var/www/devops-site/ || exit 1
if [[ $# == 0 ]]; then
    curl -fsS --max-time 10 --cacert "${CA_CERT:-$HOME/devops.crt}" "${SITE_URL:-https://devops.local}/" >/dev/null || exit 1
fi
git -C "$repo" rev-parse --short HEAD
