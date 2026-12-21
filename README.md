# permit-to-work

A permit to work on a pump, over two screens. Work may start only when the power and the suction valve are isolated — each confirmed by the person who did it — and the permit is signed by someone other than the person asking for the work. Start is never greyed out: a refusal names every condition still missing.

## What is here

- `permit_server/` — Dart MCP server (`mcp_server` from pub.dev). It keeps the isolations and the signature and serves the app's two pages as `ui://` resources.
- `permit_to_work.mbd/` — the app as a folder of JSON: `/` (isolations, Start) and `/sign` (signing), joined by navigation actions. No build step.
- `captures/` — screenshots taken from AppPlayer by `verify.py`.
- `verify.py`, `verify.sh` — the check.

## The rule

- Start before anything: refused — both isolations not confirmed, permit not signed.
- The requester (Omar) signing his own permit: refused.
- Both isolations confirmed and the supervisor's signature: work starts.

## Open it in AppPlayer

Add a server app with command `dart`, arguments `run <absolute path>/permit_server/bin/server.dart`. The server finds its own files from where it is, so no working folder is needed.

## Verify

```bash
bash verify.sh
```
