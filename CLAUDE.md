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
| `lib/root_actions/tcp_debug.rb` | The root action: answers XHR GETs with `test=ping` (`Net::Ping::External`) or `test=telnet` (`Socket.tcp`, 5 s timeout); 200 on success, 503 on failure, 400 for an unknown test; also broadcasts the result on the ActionCable `messages` channel |
| `app/views/rails_admin/main/tcp_debug.html.erb`, `app/assets/javascripts/main_tcp_debug.js`, `app/assets/stylesheets/main_tcp_debug.scss` | The form and its client side |
| `config/initializers/after_initialize.rb` | Registers the root action after boot |
| `config/locales/` | Messages (`tcp_debug_ping_ok`, `tcp_debug_telnet_ko`, …) |

## Conventions

- The action makes the server open connections to any host and port an admin types in. Keep it
  behind RailsAdmin's authorization, and never pass `host`/`port` through a shell.

## Running tests

There is no test suite. A new test belongs in a Minitest suite with a dummy app, on **PostgreSQL
only** (never SQLite), like every Thecore gem.

## Release

Bump `lib/thecore_tcp_debug/version.rb` and push to `release/3`: `.github/workflows/gempush.yml`
tags the version and publishes it to RubyGems.org. A push that doesn't change the version publishes
nothing, and no other branch ever publishes. Then, in each host app,
`bundle update thecore_tcp_debug --conservative` and commit `Gemfile.lock` together with the moved
submodule pointer.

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
  workflow Actions: CVEs in the resolved Ruby dependencies are caught by `bundler-audit` in the host
  apps' pipelines, whose `Gemfile.lock` resolves every ATOM.
- Findings never block a release: GitHub notifies the owner. When one needs work, open a GitHub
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
