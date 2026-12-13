# Behaviour inventory: thecore_tcp_debug

- **ATOM**: thecore_tcp_debug, release line 3 (3.2.0)
- **Last full audit**: none
- **Seams**: TCP debug channel (`app/channels/tcp_debug_channel.rb`, `TcpDebugChannel`) (TCP-001..002 confirmed) · tcp_debug root action (`lib/root_actions/tcp_debug.rb`: XHR `test=telnet` / `test=ping`, answers) (not drafted) · `ThecoreTcpDebug::Probe` (`tcp_open?`, `ping?`) (not drafted) · Form and client side (`tcp_debug.html.erb`, `main_tcp_debug.js`) (not drafted)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `TCP-`). Inventory, tests and code change in the same commit.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014: there is none. The gem requires
`thecore_ui_rails_admin` unconditionally and uses only Rails (`ActionCable.server.broadcast`, the host's `ApplicationCable::Channel` and its connection's `current_user`, a Rails/thecore_backend_commons host contract), Ruby's
`Socket` and `Open3`, and the system `ping` executable (`ThecoreTcpDebug::Probe.ping?` answers false
when it is missing).

| guard | seam | kind | action |
| --- | --- | --- | --- |

## TCP debug channel

The console's own Action Cable channel, `TcpDebugChannel` (`app/channels/tcp_debug_channel.rb`,
#3, maintainer decision of 2026-12-13 on thecore_backend_commons' BC-027), subscribed by
`app/assets/javascripts/main_tcp_debug.js`.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-001 | security | confirmed | `test/channels/tcp_debug_channel_test.rb` |
| TCP-002 | security | confirmed | `test/root_actions/tcp_debug_test.rb` |

**TCP-001 Admins only.** Given a WebSocket connection whose `current_user` is an admin
(`admin?` true), when it subscribes to `TcpDebugChannel`, then it streams the room `"tcp_debug"`;
a user who is not an admin, or no user, is rejected. thecore_backend_commons'
`action_cable.broadcast_record_changes` plays no part. Fixed in 3.2.0 (#3): before it, the console
subscribed to `ActivityLogChannel`, so it received the results only where record-change messages
were on, and then every authenticated user received them too.

**TCP-002 The result goes to the console's room only.** Given an XHR GET to the `tcp_debug` root
action, when it answers, then `{ topic: "tcp_debug", status:, message: { debug_status: } }` (the
same status and body as the HTTP answer) is broadcast to `"tcp_debug"` and nothing to the shared
`"messages"` room. Fixed in 3.2.0 (#3): before it, the result went to `"messages"`.

