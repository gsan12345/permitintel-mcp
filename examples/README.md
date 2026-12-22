# PermitIntel API examples

Three runnable samples and two MCP client configs. The output below is illustrative: it shows the
shape of each response, with made-up names, numbers and addresses.

```
verify_license.sh         curl. REST GET /api/v1/verify/license + the MCP verify_license tool call
search_permits.py         Python 3 + requests. address / contractor / feed modes
search_permits.mjs        Node 18+, built-in fetch, no dependencies. 4 modes
mcp-claude-desktop.json   Claude Desktop config
mcp-cursor.json           Cursor config, direct and npx-bridged forms
```

```bash
export PERMITINTEL_API_KEY=pmit_your_key   # https://permitintel.ai/trial, 14 days, no card
./verify_license.sh your_license_number
python3 search_permits.py feed 2026-10-02T00:00:00Z
node search_permits.mjs address "123 Example St"
```

## Read this before you copy a loop

License verification is at `GET /api/v1/verify/license` and roof lookup is at
`GET /api/v1/roof/{address}`. The same lookups are the `verify_license` and `roof_lookup` tools on
the MCP server at `https://permitintel.ai/api/mcp`. Both forms of the license check are in
`verify_license.sh`. License verification is not available in every state; the permit data covers
all 50.

**The change feed ends when `meta.next_cursor` is null, and at no other time.** Not on a short page,
not on an empty one. With a `trade` filter the API matches the trade after reading rows, so a bounded
scan window can hand back zero rows with plenty behind it, and `meta.scan_complete` is `false` on
those pages. Stopping early there looks exactly like success.

**Use the feed, not `from`/`to`, for anything scheduled.** In a run on 2026-10-03, a feed of records
changed since `2026-10-02` returned permits issued in **1995, 2007 and 2018**. Those are real records
arriving from public-records responses and rescrapes. A date-window poll never sees any of them.

**`disclosure` is not boilerplate.** Counts are a floor of what has been ingested, never a census of
what was filed. Word anything user-facing as "at least N on record".

**The key goes in a header.** `x-api-key` or `Authorization: Bearer`. Not the query string, which
lands in access logs, proxies and error trackers.

---

## Illustrative output

Every block below is illustrative output. Names, license numbers, permit numbers, addresses and
jurisdiction codes are made up; real jurisdiction codes come from `GET /api/v1/jurisdictions`.

### `./verify_license.sh your_license_number`

Illustrative output:

```
== REST: GET /api/v1/verify/license?license=your_license_number ==
  license_number       your_license_number
  status               Current, Active
  license_type         Certified Roofing Contractor
  effective_date       2020-04-15
  expiration_date      2028-08-31
  is_active            True
  expires_in_days      697
  verified_at          2026-10-03
  disclosure           License status reflects PermitIntel's most recent ...

== MCP: tools/call verify_license ==
{"jsonrpc":"2.0","id":1,"result":{"content":[{"type":"text","text":"your_license_number - Certified Roofing Contractor
Status: Current, Active (currently active)
Expires 2028-08-31 (697 days)"}],
"structuredContent":{"license_number":"your_license_number","status":"Current, Active",
"license_type":"Certified Roofing Contractor","effective_date":"2020-04-15",
"expiration_date":"2028-08-31","qualifier_name":null,"qualifier_license":null,
"verified_at":"2026-10-03","is_active":true,"expires_in_days":697,
"disclosure":"..."}}}
```

### `python3 search_permits.py contractor your_license_number`

Illustrative output:

```
  [5 records spent, unmetered left]
query={'mode': 'contractor', 'contractor': 'your_license_number'}  count=5
  2026-10-02  ST-EXAMPLE_COUNTY         A26-000001              $5,700  EXAMPLE ROOFING LLC      roofing
              1 EXAMPLE ST
  2026-09-29  ST-EXAMPLE_COUNTY         2026090001              $8,500  Example Roofing LLC      roofing
              2 EXAMPLE ST, SPRINGFIELD 00001
  2026-09-23  ST-SAMPLE_COUNTY          RP26-000002            $10,783  Example Roofing LLC      roofing
              3 SAMPLE AVE, 00002
  2026-09-23  ST-SAMPLE_COUNTY          T26000003                    -  Example Roofing LLC      roofing
              4 Sample Ct, Riverton 00003
  2026-09-23  ST-SAMPLE_COUNTY          T26000004                    -  Example Roofing LLC      roofing
              5 Sample Ave, Riverton 00003

Disclosure, and it belongs in whatever you show a user:
  Permit data reflects records PermitIntel has ingested and is not represented as a complete record
  of all permits.
```

### `python3 search_permits.py feed 2026-10-02T00:00:00Z`

Illustrative output, trimmed to the rows that make the point. Note the issue dates against a feed
cursor of 2026-10-02:

```
page 3: 5 rows (scan_complete=True)
  2007-05-31  ST-EXAMPLE_CITY           100001-000001-PL             -  EXAMPLE PLUMBING LLC     plumbing
              10 EXAMPLE CIR, Springfield
  ----------  ST-EXAMPLE_COUNTY-TOWN   BPC-2025-00001         $98,000  Example Roofing LLC      roofing
              11 Example Ave, Springfield 00001
  ----------  ST-SAMPLE_COUNTY          BLD-H-000001            $4,100  -                        hvac
              12 SAMPLE CIR, RIVERTON 00003
  1995-07-13  ST-SAMPLE_COUNTY-TOWN     95-00000001             $2,500  -                        roofing
              13 SAMPLE AVE, RIVERTON 00003
  2018-05-31  ST-SAMPLE_COUNTY-CITY     2018-00000001-00            $1  -                        -
              14 SAMPLE RD, RIVERTON 00003
stopping this demo after 3 pages; cursor is still live, 15 rows so far
```

Two rows have no issue date at all. When the source publishes none, the API serves `null` rather
than inventing one.

### `node search_permits.mjs address "123 Example St"`

Illustrative output:

```
  [5 records spent, unmetered left]
query={"mode":"address","address":"123 Example St"}  count=5
  2026-08-28  ST-EXAMPLE_COUNTY-CITY    BD26000001001MA0       $10,000  EXAMPLE HVAC LLC           hvac
              123 EXAMPLE ST, Springfield 00001
  2026-07-30  ST-EXAMPLE_COUNTY-CITY    BD24000002001P00       $10,000  EXAMPLE PLUMBING LLC       general
              123 EXAMPLE ST # 1501, Springfield 00001
  2026-07-24  ST-EXAMPLE_COUNTY-CITY    BD24000002001E00        $4,200  EXAMPLE ELECTRIC LLC       general
              123 EXAMPLE ST # 1501, Springfield 00001
  2026-03-31  ST-EXAMPLE_COUNTY-CITY    BD24000002001B00       $36,000  EXAMPLE BUILDERS INC       general
              123 EXAMPLE ST, Springfield 00001
  2025-11-05  ST-EXAMPLE_COUNTY         2026000001             $34,000  EXAMPLE CONTRACTING LLC    -
              123 EXAMPLE ST           1501, SPRINGFIELD 00001
```

One address can show under two jurisdiction codes, a city and its county. That is normal and not a
duplicate: city and county both issue permits for the same building.

### `node search_permits.mjs license your_license_number`

Illustrative output:

```
  license_number       your_license_number
  business_name        Example Roofing LLC
  license_type         Certified Roofing Contractor
  license_status       Current, Active
  license_effective    2020-04-15
  license_expiration   2028-08-31
  permits on record    4176
  links.permits        /v1/permits?contractor=your_license_number&limit=100
```

### MCP handshake

`POST https://permitintel.ai/api/mcp` with `initialize`:

```json
{"jsonrpc":"2.0","id":1,"result":{
  "protocolVersion":"2025-06-18",
  "capabilities":{"tools":{"listChanged":false}},
  "serverInfo":{"name":"permitintel","title":"PermitIntel","version":"1.0.0"}}}
```

`tools/list` works without a key, so a client can read the surface before signing up. It returns
40 tools, including `verify_license`, `search_permits`, `lookup_contractor` and `roof_lookup`.

A `GET` on `/api/mcp` returns **405 by design**. If a connectivity test reports 405, something
issued a GET; the server is fine.
