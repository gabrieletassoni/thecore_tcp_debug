# Changelog

## [3.3.2] - 2026-12-24

### Changed
- **Published through RubyGems trusted publishing, with no stored API key** (gabrieletassoni/thecore_devcontainer#107, spec #101): `.github/workflows/gempush.yml` no longer passes `RUBYGEMS_AUTH_TOKEN` to the ATOM CI line, which then gets a short-lived credential from RubyGems by proving the workflow's identity (trusted publisher: repository `gabrieletassoni/thecore_tcp_debug`, workflow repository `gabrieletassoni/thecore`, workflow file `atom-ci.yml`, no environment). The gem's code is unchanged. Hosts: nothing to do.

## [3.3.1] - 2026-12-13

### Fixed
- **A blank host answers 400 "Host required." and is never probed** (#14, TCP-007, TCP-011, TCP-016): a missing, empty or whitespace-only `host` in `test=telnet` or `test=ping` answers `400` with `{"debug_status":"Host required."}` (Italian `"Host obbligatorio."`, new key `tcp_debug_host_required`), and `ThecoreTcpDebug::Probe.tcp_open?` is `false` for a blank host without connecting, as `ping?` already was. Before it, a blank telnet host reached `Socket.tcp("", port)`, which getaddrinfo reads as `0.0.0.0`, the server itself: the answer was `200` "responded successfully" when something listened on that port on the server (a CI runner's PostgreSQL) and `503` elsewhere; a ping without a host answered `503` "The network address - is not responding to ping.". The console shows the new message in red like any other non-200 answer. Coverage floor raised to line 96.5%, branch 95.8%.

## [3.3.0] - 2026-12-13

Phase B of the ATOM test standard (gabrieletassoni/thecore#43): `docs/BEHAVIOUR_INVENTORY.md` confirmed by the maintainer (every seam, 28 entries), every critical entry covered by an id-named test (#11-#13), coverage floor raised to line 96.3%, branch 95.2%.

### Changed
- **Host and port are stripped in both tests** (#4, TCP-009, TCP-010): a pasted ` db ` / ` 5432 ` works in the telnet row as in the ping row, and the message shows the stripped value.
- **One log line per answer** (#5, TCP-015): every XHR answer of the `tcp_debug` action writes `[tcp_debug] user_id=<id> test="ping" host="…" port=… status=<HTTP status>` at info level (values `inspect`ed, so a typed newline cannot forge a line). Authorization is unchanged.
- **The telnet probe resolves the name within 5 s** (#6, TCP-016): `Socket.tcp(..., connect_timeout: 5, resolv_timeout: 5)`, so a slow DNS cannot hold a web thread past about 10 s.
- **The console reads the action URL from the page** (#7, TCP-021): the view writes `data-url` (`rails_admin.tcp_debug_path`); before, the script passed a literal `"#{...}"` string that only worked because the page is the action itself.

### Fixed
- **The answer is written as text** (#8, TCP-022): `.text()` instead of `.html()`, so a typed `<img src=x onerror=…>` is shown, not run (self-XSS).
- **A non-JSON answer shows "Request failed (HTTP <status>)"** (#9, TCP-023; `tcp_debug_request_failed`, "Richiesta fallita" in Italian): an expired session (401), a denial or a 500 used to leave the area empty with a script error.

### Removed
- **`config/initializers/add_to_db_migration.rb` and `db/seeds.rb`** (#10): the initializer added `<gem>/db/migrate`, a folder the gem never shipped, to the host's migration paths; the seed only printed `Seeding from Thecore TCP Debug`. Hosts: nothing to do (`thecore:db:seed` skips an engine without seeds).

## [3.2.0] - 2026-12-13

### Changed
- **The TCP debug console has its own admin-only channel** (#3, thecore_backend_commons BC-027): `TcpDebugChannel` (room `"tcp_debug"`) accepts only a connection whose `current_user` is an admin, and the `tcp_debug` root action broadcasts each result there (`{ topic: "tcp_debug", status:, message: }`, unchanged shape). `main_tcp_debug.js` subscribes to it. Until 3.1.0 the results went to thecore_backend_commons' shared `"messages"` room through `ActivityLogChannel`: received only where `action_cable.broadcast_record_changes` was on, and then by every authenticated user. Nothing of this gem uses `ActivityLogChannel` or `"messages"` any more; the console works whatever that setting holds. The probe answer (HTTP) is unchanged. Hosts: `bundle update thecore_tcp_debug --conservative`; no frontend subscribed to the old room for these messages.

## [3.1.0] - 2026-12-10

### Changed
- **On the ATOM test standard** (#2): CI is the thin caller of the ATOM CI line `atom-ci/v3` (lint frozen on 2026-12-10, Dummy app tests on PostgreSQL with a coverage floor, gem SBOM on the GitHub release, brakeman, bundler-audit, blocking licence gate); the gemspec requires `rails >= 8.1, < 8.2`; `docs/BEHAVIOUR_INVENTORY.md` (no optional integrations).
- **Ping without net-ping** (#1): `ThecoreTcpDebug::Probe.ping?` runs the system `ping -c 1 -W 5 <host>` through Open3 without a shell, as net-ping's `External` check did, and refuses a host starting with `-`. The root action's answers are unchanged.

### Removed
- **The `net-ping` dependency** (Artistic-2.0, and with it `cap2`), so `Net::Ping` is no longer loaded by this gem: a host that used `Net::Ping` itself must declare `net-ping` in its own Gemfile.
