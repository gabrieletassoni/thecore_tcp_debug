# Changelog

## [3.2.0] - 2026-12-13

### Changed
- **The TCP debug console has its own admin-only channel** (#3, thecore_backend_commons BC-027): `TcpDebugChannel` (room `"tcp_debug"`) accepts only a connection whose `current_user` is an admin, and the `tcp_debug` root action broadcasts each result there (`{ topic: "tcp_debug", status:, message: }`, unchanged shape). `main_tcp_debug.js` subscribes to it. Until 3.1.0 the results went to thecore_backend_commons' shared `"messages"` room through `ActivityLogChannel`: received only where `action_cable.broadcast_record_changes` was on, and then by every authenticated user. Nothing of this gem uses `ActivityLogChannel` or `"messages"` any more; the console works whatever that setting holds. The probe answer (HTTP) is unchanged. Hosts: `bundle update thecore_tcp_debug --conservative`; no frontend subscribed to the old room for these messages.

## [3.1.0] - 2026-12-10

### Changed
- **On the ATOM test standard** (#2): CI is the thin caller of the ATOM CI line `atom-ci/v3` (lint frozen on 2026-12-10, Dummy app tests on PostgreSQL with a coverage floor, gem SBOM on the GitHub release, brakeman, bundler-audit, blocking licence gate); the gemspec requires `rails >= 8.1, < 8.2`; `docs/BEHAVIOUR_INVENTORY.md` (no optional integrations).
- **Ping without net-ping** (#1): `ThecoreTcpDebug::Probe.ping?` runs the system `ping -c 1 -W 5 <host>` through Open3 without a shell, as net-ping's `External` check did, and refuses a host starting with `-`. The root action's answers are unchanged.

### Removed
- **The `net-ping` dependency** (Artistic-2.0, and with it `cap2`), so `Net::Ping` is no longer loaded by this gem: a host that used `Net::Ping` itself must declare `net-ping` in its own Gemfile.
