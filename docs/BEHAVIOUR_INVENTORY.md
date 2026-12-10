# Behaviour inventory: thecore_tcp_debug

- **ATOM**: thecore_tcp_debug, release line 3 (3.1.0)
- **Last full audit**: none
- **Seams**: tcp_debug root action (`lib/root_actions/tcp_debug.rb`: XHR `test=telnet` / `test=ping`, answers and ActionCable broadcast) (not drafted) · `ThecoreTcpDebug::Probe` (`tcp_open?`, `ping?`) (not drafted) · Form and client side (`tcp_debug.html.erb`, `main_tcp_debug.js`) (not drafted)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `TCP-`, to
confirm with the first draft). Inventory, tests and code change in the same commit.

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014: there is none. The gem requires
`thecore_ui_rails_admin` unconditionally and uses only Rails (`ActionCable.server.broadcast`), Ruby's
`Socket` and `Open3`, and the system `ping` executable (`ThecoreTcpDebug::Probe.ping?` answers false
when it is missing).

| guard | seam | kind | action |
| --- | --- | --- | --- |
