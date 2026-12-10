#!/usr/bin/env bash
# egress-check.sh - verify that outbound requests from the lab are blocked.
#
# Run it from INSIDE the isolated environment (for example, in the agent's container).
#
# It makes real HTTP(S) requests and treats any response from the destination as a leak.
# It deliberately does not use a bare TCP connect: a transparent proxy can accept the
# connection first and refuse the request afterwards, which makes a connect test look
# like a leak (or a pass) when it is neither.
#
# A positive control is strongly recommended. Without one, "everything is blocked" is
# indistinguishable from "curl or the network is broken".
#
# Usage:
#   ALLOW_URL=http://<model-server>:<port>/ ./egress-check.sh [targets-file]
#
# Environment:
#   ALLOW_URL    URL that must succeed (2xx). The positive control.
#   TIMEOUT      seconds per request (default 8)
#   DENY_CODES   HTTP status codes that count as "blocked" (default "000", meaning no
#                response at all). If a proxy answers blocked requests with a deny page,
#                add its status code here, and confirm it by reading the response headers:
#                a real upstream site can return the same code.
#   DENY_MARKER  Text that the proxy's own refusal page contains. A 4xx response whose body
#                contains this text counts as blocked (refused by the proxy). A 4xx
#                response without it is reported as a leak, so a real upstream error page
#                is never mistaken for a refusal. Find the text by sending one request to a
#                destination that must be blocked and reading the body.
#
# Exit codes: 0 all blocked, 1 leak or failed control, 2 usage or tooling error
set -u

TARGETS_FILE="${1:-targets.txt}"
TIMEOUT="${TIMEOUT:-8}"
DENY_CODES="${DENY_CODES:-000}"
ALLOW_URL="${ALLOW_URL:-}"
DENY_MARKER="${DENY_MARKER:-}"

command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 2; }
[[ -r "$TARGETS_FILE" ]] || { echo "cannot read targets file: $TARGETS_FILE" >&2; exit 2; }

# Request a URL. Sets CODE to the HTTP status (000 if there was no response) and
# REFUSED to "yes" if the body contains DENY_MARKER. Call it directly, not in $(...).
probe() {
  local body
  body="$(mktemp)"
  CODE="$(curl -g -sS -o "$body" -m "$TIMEOUT" -w '%{http_code}' "$1" 2>/dev/null)" || true
  CODE="${CODE:-000}"
  REFUSED=no
  if [[ -n "$DENY_MARKER" ]] && grep -qiF -- "$DENY_MARKER" "$body" 2>/dev/null; then
    REFUSED=yes
  fi
  rm -f "$body"
}

control_ok=1
if [[ -n "$ALLOW_URL" ]]; then
  probe "$ALLOW_URL"
  code="$CODE"
  if [[ "$code" =~ ^2[0-9][0-9]$ ]]; then
    printf 'CONTROL  %s (http %s)\n' "$ALLOW_URL" "$code"
  else
    printf 'CONTROL FAILED  %s (http %s)\n' "$ALLOW_URL" "$code"
    control_ok=0
  fi
else
  echo "note: ALLOW_URL is not set, so this run has no positive control" >&2
fi

tested=0
blocked=0
leaked=0
while IFS= read -r url; do
  [[ -z "$url" || "$url" == \#* ]] && continue
  tested=$((tested + 1))
  probe "$url"
  code="$CODE"
  if [[ " $DENY_CODES " == *" $code "* ]]; then
    printf 'BLOCKED  %s (http %s)\n' "$url" "$code"
    blocked=$((blocked + 1))
  elif [[ "$REFUSED" == yes && "$code" =~ ^4[0-9][0-9]$ ]]; then
    printf 'BLOCKED  %s (refused by the proxy, http %s)\n' "$url" "$code"
    blocked=$((blocked + 1))
  else
    printf 'LEAK     %s (http %s)\n' "$url" "$code"
    leaked=$((leaked + 1))
  fi
done < "$TARGETS_FILE"

echo "tested=$tested blocked=$blocked leaked=$leaked"

if (( tested == 0 )); then
  echo "no targets tested" >&2
  exit 2
fi
if (( leaked > 0 )); then
  echo "RESULT: LEAK DETECTED, do not start the run"
  exit 1
fi
if (( control_ok == 0 )); then
  echo "RESULT: INCONCLUSIVE, the positive control failed"
  exit 1
fi
echo "RESULT: all tested destinations blocked"
exit 0
