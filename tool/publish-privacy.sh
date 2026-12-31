#!/usr/bin/env bash
# Publish docs/privacy/index.html to https://falllineapp.co.uk/privacy/ (and the
# old host https://ski-tracker.maxkendall.com/privacy/, same folder) on server1.
# Nginx must already have the /privacy/ location (see server/README-infra.md).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
src="$root/docs/privacy/index.html"
test -f "$src"
host="${1:-server1}"
dest=/var/www/ski-tracker-public/privacy
tmp="$dest/.index.html.tmp.$$"
ssh -- "$host" "mkdir -p '$dest' && chmod 755 /var/www/ski-tracker-public '$dest'"
trap 'ssh -- "$host" "rm -f '\''$tmp'\''" >/dev/null 2>&1 || true' EXIT
scp -q -- "$src" "$host:$tmp"
ssh -- "$host" "chmod 644 '$tmp' && mv -f '$tmp' '$dest/index.html'"
trap - EXIT
echo "Published $src to $host:$dest/index.html"
