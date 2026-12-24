# thecore_tcp_debug — AI Context

## What this is

A Rails engine gem (Ruby, with a little JavaScript/SCSS) of the Thecore framework: a RailsAdmin
**root action**, `tcp_debug`, for network diagnostics from the admin UI. Given a host it runs a
`ping`, and given a host and port it tries a TCP connection ("telnet"), so an admin can check whether
the server reaches a customer's SQL Server, SMB share or SMTP. Host apps get it through
`thecore-example-overrides`. Part of the framework documented at
https://github.com/gabrieletassoni/thecore/tree/release/3.

## Key files

| File | Purpose |
|---|---|
| `lib/root_actions/tcp_debug.rb` | The root action: answers XHR GETs with `test=ping` or `test=telnet` (host and port stripped); 200 on success, 503 on failure, 400 for an unknown test or a blank host (never probed: getaddrinfo reads `""` as the server itself, #14); writes one `[tcp_debug]` info log line per answer (user id, test, host, port, status) and broadcasts the result through `TcpDebugChannel` |
| `app/channels/tcp_debug_channel.rb` | `TcpDebugChannel`: the console's own Action Cable room `"tcp_debug"`, admins only (#3); never thecore_backend_commons' shared `"messages"` room |
| `lib/thecore_tcp_debug/probe.rb` | `ThecoreTcpDebug::Probe`: `tcp_open?` (`Socket.tcp`, 5 s connect and resolve timeouts) and `ping?` (the system `ping -c 1 -W 5` through Open3, no shell; a host starting with `-` is refused). Replaced net-ping (Artistic-2.0) in 3.1.0 (#1) |
| `app/views/rails_admin/main/tcp_debug.html.erb`, `app/assets/javascripts/main_tcp_debug.js`, `app/assets/stylesheets/main_tcp_debug.scss` | The form and its client side: the page's `#tcp-debug` wrapper carries `data-url` (the action's path) and `data-request-failed`; the script writes answers with `.text()`, never `.html()` |
| `config/initializers/after_initialize.rb` | Registers the root action after boot |
| `config/locales/` | Messages (`tcp_debug_ping_ok`, `tcp_debug_telnet_ko`, …) |

## Conventions

- The action makes the server open connections to any host and port an admin types in. Keep it
  behind RailsAdmin's authorization, and never pass `host`/`port` through a shell. Every answer
  keeps its log line, with the typed values `inspect`ed so a newline cannot forge a line.

## Running tests

Minitest in the Dummy app `test/dummy` (copied from thecore_ui_rails_admin's), on **PostgreSQL
only**, never SQLite. `test/dummy/config/boot.rb` keeps `DATABASE_URL`'s server but always uses
this gem's own database (`THECORE_TCP_DEBUG_TEST_DB` in test, default `thecore_tcp_debug_test`);
the tables a RailsAdmin request needs are created by `test/support/rails_admin_request_tables.rb`.

```bash
bundle install
(cd test/dummy && RAILS_ENV=test bin/rails db:create)
bundle exec rake test
```

The ping tests run the system `ping` against 127.0.0.1 and a name that cannot resolve.
The page tests render the RailsAdmin page with `RailsAdmin.config.asset_source = :webpack` (the
Dummy app has no asset pipeline); no test runs a browser, so the script's contract with the page is
checked on its source.

## CI and release

The ATOM test standard (thecore docs/GUIDE.md section 4.2.3). `.github/workflows/gempush.yml` is
only a thin caller of the ATOM CI line `atom-ci/v3` (lint, Dummy app tests with the
`.coverage-floor.yml` floor, gem SBOM, brakeman + bundler-audit, blocking licence gate; release and
nightly), never a copy of its jobs. A version in `lib/thecore_tcp_debug/version.rb` with no tag
yet, pushed to `release/3`, is published to RubyGems only when every job is green, through
trusted publishing (the caller passes no secret, no API key is stored), with the SBOM and the
JUnit report on the GitHub release. Lint blocks since the 2026-12-10 freeze in
`.rubocop_todo.yml`: new code adds no offence, old ones are fixed when touched, never by mass
autocorrect. Never bump the version unless a release is intended. Then, in each host app,
`bundle update thecore_tcp_debug --conservative` and commit `Gemfile.lock` together with the moved
submodule pointer.

Behaviour inventory: `docs/BEHAVIOUR_INVENTORY.md` (thecore ADR 0013); its Optional integrations
section classifies every guard on a constant outside the gemspec's closure (ADR 0014).

## Security scanning

Configured in the GitHub repository settings, not in files:

- **CodeQL** default setup (Ruby, the Actions workflows, and JavaScript/TypeScript where the gem
  ships any): on every push to `release/3`, on pull requests and weekly. Findings: Security → Code
  scanning.
- **Secret scanning with push protection**: a push containing a recognised secret is rejected. It
  is the only check that blocks anything. If it fires on a real secret, remove it from the commit and
  rotate the secret; never bypass it.
- **Dependabot alerts and security updates**, but no `dependabot.yml`, so no routine version-bump
  pull requests. This gem commits no `Gemfile.lock`, so Dependabot only sees the gemspec and the
  workflow Actions: CVEs in the resolved Ruby dependencies are caught by the ATOM CI line's
  bundler-audit (blocking at release and nightly) and in the host apps' pipelines.
- CodeQL findings never block a release (brakeman and bundler-audit on the ATOM CI line do): GitHub notifies the owner. When one needs work, open a GitHub
  issue (see Agent skills).

## Agent skills

### Issue tracker

Tasks, issues, bugs, tickets and specs for this repository live **only** in its GitHub Issues
(`gabrieletassoni/thecore_tcp_debug`), handled with the `gh` CLI. See `docs/agents/issue-tracker.md`.

**Mandatory rule.** Whenever a skill or development work creates, reads, updates, comments on,
assigns, blocks or closes a task, issue, bug, ticket or spec (for example /to-tickets, /to-spec,
/triage, /wayfinder, /implement, /diagnosing-bugs, /code-review, closing a piece of work, a bug found
during a session), do it in this repository's GitHub Issues following `docs/agents/issue-tracker.md`.
Never use private tracker, `.scratch/` or local Markdown files as a tracker: private tracker is only for the repositories
on Bancolini's GitLab. `#123` means a GitHub issue number of this repository. If `gh` doesn't work,
stop and say so instead of falling back to another tracker.

### Triage labels

The five canonical triage roles map to GitHub labels with the same name (`needs-triage`,
`needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root, created lazily when the first
term or decision is resolved. See `docs/agents/domain.md`.

### Skills

Matt Pocock's skills come from the `mattpocock-skills` Claude Code plugin installed on the
developer's **host** (`claude plugins install mattpocock-skills`, official marketplace), never
vendored here: no `.agents/skills/`, `.claude/commands/` or `skills-lock.json`. Its `ask-matt` skill
maps how the skills connect.
