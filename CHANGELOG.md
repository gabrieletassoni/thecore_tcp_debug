# Changelog

## [3.1.0] - 2026-12-10

### Changed
- **On the ATOM test standard** (#2): CI is the thin caller of the ATOM CI line `atom-ci/v3` (lint frozen on 2026-12-10, Dummy app tests on PostgreSQL with a coverage floor, gem SBOM on the GitHub release, brakeman, bundler-audit, blocking licence gate); the gemspec requires `rails >= 8.1, < 8.2`; `docs/BEHAVIOUR_INVENTORY.md` (no optional integrations).
- **Ping without net-ping** (#1): `ThecoreTcpDebug::Probe.ping?` runs the system `ping -c 1 -W 5 <host>` through Open3 without a shell, as net-ping's `External` check did, and refuses a host starting with `-`. The root action's answers are unchanged.

### Removed
- **The `net-ping` dependency** (Artistic-2.0, and with it `cap2`), so `Net::Ping` is no longer loaded by this gem: a host that used `Net::Ping` itself must declare `net-ping` in its own Gemfile.
