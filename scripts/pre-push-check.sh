#!/usr/bin/env bash
# pre-push-check.sh - fail if tracked files contain things that should not be published.
#
# Checks tracked files for:
#   1. IPv4 addresses (loopback, 0.0.0.0, documentation ranges and 1.1.1.1 are allowed)
#   2. MAC addresses
#   3. Any word or phrase listed in a private deny-list (host names, user names, ...)
#
# The deny-list is NOT part of the repo. Create it once, one entry per line:
#   printf '%s\n' 'my-host-name' 'my-login-name' > ~/.lab-denylist
#
# Run by hand:   ./scripts/pre-push-check.sh
# Or as a hook:  cp scripts/pre-push-check.sh .git/hooks/pre-push && chmod +x .git/hooks/pre-push
set -u

cd "$(git rev-parse --show-toplevel)" || exit 2

DENYLIST="${DENYLIST:-$HOME/.lab-denylist}"
status=0

ipv4='([0-9]{1,3}\.){3}[0-9]{1,3}'
allowed='^(127\.0\.0\.1|0\.0\.0\.0|1\.1\.1\.1|192\.0\.2\.[0-9]+|198\.51\.100\.[0-9]+|203\.0\.113\.[0-9]+)$'

# 1. IPv4 addresses
while IFS= read -r hit; do
  ip="${hit##*:}"
  if ! [[ "$ip" =~ $allowed ]]; then
    echo "IP address:  $hit"
    status=1
  fi
done < <(git grep -nIoE "$ipv4" -- . ':!scripts/pre-push-check.sh' || true)

# 2. MAC addresses
mac='([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}'
while IFS= read -r hit; do
  echo "MAC address: $hit"
  status=1
done < <(git grep -nIoE "$mac" -- . ':!scripts/pre-push-check.sh' || true)

# 3. Private deny-list
if [[ -r "$DENYLIST" ]]; then
  tmp="$(mktemp)"
  grep -v '^[[:space:]]*$' "$DENYLIST" > "$tmp" || true
  if [[ -s "$tmp" ]]; then
    while IFS= read -r hit; do
      echo "Deny-list:   $hit"
      status=1
    done < <(git grep -nIiF -f "$tmp" -- . ':!scripts/pre-push-check.sh' || true)
  fi
  rm -f "$tmp"
else
  echo "warning: no deny-list at $DENYLIST, so host and user names are not checked" >&2
fi

if (( status == 0 )); then
  echo "pre-push check: clean"
else
  echo "pre-push check: FAILED, fix the lines above before pushing" >&2
fi
exit "$status"
