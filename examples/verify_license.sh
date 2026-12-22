#!/usr/bin/env bash
# Verify a contractor license with PermitIntel.
#
# License verification is at GET /api/v1/verify/license, and the same lookup is
# the verify_license tool on the MCP server at https://permitintel.ai/api/mcp.
# Both forms are shown. Pick whichever matches what you are building.
# License verification is not available in every state; the permit data covers
# all 50.
#
#   export PERMITINTEL_API_KEY=pmit_your_key
#   ./verify_license.sh your_license_number
#
# Get a key: https://permitintel.ai/trial (14 days, no card).
set -euo pipefail

LICENSE="${1:?Usage: ./verify_license.sh your_license_number}"
: "${PERMITINTEL_API_KEY:?Set PERMITINTEL_API_KEY to your pmit_ key}"

echo "== REST: GET /api/v1/verify/license?license=${LICENSE} =="
# The key goes in a header, never in the URL: a URL ends up in access logs,
# shell history and error trackers.
curl -sS -G "https://permitintel.ai/api/v1/verify/license" \
  --data-urlencode "license=${LICENSE}" \
  -H "x-api-key: ${PERMITINTEL_API_KEY}" \
  | python3 -c '
import json, sys
d = json.load(sys.stdin)
if "error" in d:
    sys.exit("%s: %s" % (d.get("error"), d.get("message")))
for k in ("license_number", "status", "license_type", "effective_date",
          "expiration_date", "is_active", "expires_in_days", "verified_at"):
    print("  %-20s %s" % (k, d.get(k)))
print("  %-20s %s" % ("disclosure", (d.get("disclosure") or "")[:50] + "..."))
'

echo
echo "== MCP: tools/call verify_license =="
# The MCP server speaks JSON-RPC over POST. A GET returns 405 by design, so if
# you see a 405, that is the method, not an outage. Accept must allow
# text/event-stream: the transport is streamable-http.
curl -sS -X POST https://permitintel.ai/api/mcp \
  -H "Authorization: Bearer ${PERMITINTEL_API_KEY}" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/call\",
       \"params\":{\"name\":\"verify_license\",\"arguments\":{\"license\":\"${LICENSE}\"}}}"
echo
