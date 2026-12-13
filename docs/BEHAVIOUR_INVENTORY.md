# Behaviour inventory: thecore_tcp_debug

- **ATOM**: thecore_tcp_debug, release line 3 (3.2.0)
- **Last full audit**: none (full draft 2026-12-13, Phase B of thecore#43; to confirm)
- **Seams**: [tcp_debug root action](#tcp_debug-root-action) · [`ThecoreTcpDebug::Probe`](#thecoretcpdebugprobe) · [TCP debug channel](#tcp-debug-channel) · [Form and client side](#form-and-client-side) · [Engine wiring](#engine-wiring)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `TCP-`). Inventory, tests and code change in the same commit.

Every shipped file belongs to one seam: `lib/root_actions/tcp_debug.rb` (root action);
`lib/thecore_tcp_debug/probe.rb` (Probe); `app/channels/tcp_debug_channel.rb` (channel);
`app/views/rails_admin/main/tcp_debug.html.erb`, `app/assets/javascripts/main_tcp_debug.js`,
`app/assets/stylesheets/main_tcp_debug.scss` and `config/locales/*.yml` (form and client side);
`lib/thecore_tcp_debug.rb`, `lib/thecore_tcp_debug/engine.rb`, `lib/thecore_tcp_debug/version.rb`,
`config/initializers/{after_initialize,assets,add_to_db_migration}.rb` and `db/seeds.rb` (engine wiring).

Values below come from probes in the Dummy app on PostgreSQL on 2026-12-13 (scratch database
`probe_tcp_debug_s4`, a scratch test deleted afterwards, output kept outside the repo), with rails
8.1.4.1, rails_admin 3.3.1, thecore_ui_rails_admin 3.13.0, thecore_auth_commons 3.17.0,
thecore_backend_commons 3.18.0, cancancan 3.7.1, devise 5.0.4. The Dummy app's `Ability` includes
thecore_auth_commons' `ThecoreAuthCommonsCanCanCanConcern`, so authorization is the hosts' real one.
The Dummy app cannot render a RailsAdmin HTML page (`Unknown asset_source: invalid` from
rails_admin's `_head.html.erb:31`: no asset pipeline in the Dummy app), so the page itself is read only.
"Read only" marks a value taken from the code without a probe.

Callers: every release/3 host resolves thecore_tcp_debug 3.2.0, all through thecore-spot-overrides
(`lib/thecore_spot_overrides.rb:3` requires it; its `test/runtime_dependencies_test.rb` forbids the
net-ping 3.0.x line): mydeli-default, mydeli-luxottica, myiot-default, myprint-default, mytask-default,
mytrack-default, mywarehouse-bancolini, mywarehouse-default, mywarehouse-depetro, mywarehouse-imas and
MyTask IMAS (the backend). No host Gemfile names it directly (only a commented `path:` line). The only
code outside the gem that names it is MyTask IMAS's system test
`test/system/rails_admin_custom_actions_test.rb:17` (visits `/app/tcp_debug` as an admin and checks the
page is healthy); thecore_generators and mytask carry it only in comments as the example root action.
The page's script is loaded by thecore_ui_rails_admin's layout (`_controller_assets.html.erb`,
`main_<action>.js` / `.css`), and `App.cable` comes from thecore_ui_rails_admin's
`channels/index.js`. The ping needs the system `ping`: the deploy image installs `iputils-ping`
(thecore_devcontainer `Dockerfile.common:16`).

## tcp_debug root action

`RailsAdmin::Config::Actions.add_action "tcp_debug", :base, :root` in `lib/root_actions/tcp_debug.rb`,
required after boot (TCP-027). Route `GET <rails_admin mount>/tcp_debug` (`/app/tcp_debug` in every
host), `rails_admin.tcp_debug_path`. A non-XHR GET renders the form (Form and client side); an XHR GET
runs one probe (`ThecoreTcpDebug::Probe`) from the **server** and answers JSON
`{"debug_status": <message>}`, broadcasting the same result to the console's room (TCP-002). Callers:
the console's own script (TCP-024) and MyTask IMAS's system test (page render only).

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-003 | security | proposed | none (the suite signs in admins only) |
| TCP-004 | host contract | proposed | none |
| TCP-005 | other | proposed | none (read only: the Dummy app cannot render the page) |
| TCP-006 | host contract | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` |
| TCP-007 | host contract | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` |
| TCP-008 | other | proposed | none |
| TCP-009 | other | proposed | none |
| TCP-010 | host contract | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` |
| TCP-011 | security | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` (`-V`, unresolvable name) |
| TCP-012 | host contract | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` |
| TCP-013 | other | proposed | none |
| TCP-014 | other | proposed | none |
| TCP-015 | security | proposed | none |

**Open questions**

1. TCP-009, the telnet test passes `host` to `Socket.tcp` untouched (`" db "` fails, 503) while the ping
   strips it (`" 127.0.0.1 "` answers 200); both messages echo the untrimmed value. Options: (a) keep;
   **(b) ★ recommended**: strip `host` and `port` for both tests (and in the message), so a pasted value
   with spaces works the same way in both rows of the form; (c) reject a value with spaces with 400.
2. TCP-015, any admin can make the server open a TCP connection to any host and port (and ping any
   host), with no trace other than the request log: the console is also a port scanner of the
   customer's LAN from inside the server. Options: (a) keep as is (admin-only diagnostics, intended);
   **(b) ★ recommended**: keep it admin-only and add one `Rails.logger.info` line per probe (user id,
   test, host, port, outcome), backward compatible for the console; (c) also write each probe to the
   activity log table; (d) restrict to a configurable list of ports or networks (breaks ad-hoc checks
   of customer services).
3. TCP-015, each probe holds a web worker thread for up to about 5 s (10.255.255.1: 5.01 s for both
   tests), and name resolution is not under the 5 s timeout for the telnet test (`Socket.tcp` has no
   `resolv_timeout`). Options: **(a) ★ recommended**: keep the 5 s timeout and add
   `resolv_timeout: 5` to `Socket.tcp`, so a slow DNS cannot hold a thread longer than 10 s; (b) keep;
   (c) run the probe in a job and answer through the channel only (changes the console's flow).

**TCP-003 Who reaches the action.** Given the hosts' Ability (thecore_auth_commons: an admin
`can :manage, :all`; everyone else gets thecore_ui_rails_admin's `can :access, :rails_admin` and
`can :read, :dashboard` plus their role permissions), when a user sends
`GET /app/tcp_debug?test=ping&host=127.0.0.1` with `X-Requested-With: XMLHttpRequest`, then an admin
gets the probe answer; a signed-in user who is not an admin and has no role permission on `tcp_debug`
gets `302` to `http://www.example.com/app/` (RailsAdmin's denial; `Ability.new(user).can?(:tcp_debug, nil)`
is `false`), and no probe runs; no session gets `401` with the body
`You need to sign in or sign up before continuing.`. A role permission `can tcp_debug` (target `all`)
lets a non-admin in (read only: RailsAdmin's CanCanCan adapter authorizes the action name).

**TCP-004 The action is a GET-only root action in the sidebar.** Given the app booted, then
`RailsAdmin::Config::Actions.find(:tcp_debug)` has `http_methods` `[:get]`, `show_in_sidebar` `true`,
`show_in_navigation` `false`, `link_icon` `"fas fa-heartbeat"`, `authorization_key` `:tcp_debug`,
`route_fragment` `"tcp_debug"`, and the root actions are, in order,
`[:dashboard, :general_computation, :active_job_monitor, :push_notification_test, :tcp_debug]` in the
Dummy app; menu, breadcrumb and title are `Network Debug` (`Debug di Rete` in Italian). `PUT` and
`DELETE /app/tcp_debug` answer `404`; `POST /app/tcp_debug` is not this action: it matches RailsAdmin's
`index` route for a model named `tcp_debug` (in the Dummy app a 500 from the layout; read only in a host).

**TCP-005 A non-XHR GET renders the form and runs nothing.** Given an admin, when
`GET /app/tcp_debug` without `X-Requested-With` (with or without `test`/`host`/`port`), then the
`rails_admin/main/tcp_debug` view renders in the RailsAdmin layout (Form and client side) and no probe
and no broadcast happen (read only: the controller block renders only inside `if request.xhr?`; MyTask
IMAS's system test checks the page renders).

**TCP-006 Telnet to an open port answers 200.** Given an admin and a host that accepts TCP
connections on the port (the Dummy's `db:5432`), when the XHR GET has `test=telnet&host=db&port=5432`,
then `200` with `{"debug_status":"The network address db on port 5432 responded successfully."}`.

**TCP-007 Telnet that does not connect answers 503.** Given an admin, when the XHR GET has
`test=telnet` and the connection is refused, times out or cannot be attempted, then `503` with
`{"debug_status":"The network address <host> on port <port> did not respond before timeout, please check that it is online and the service on the indicated port is active."}`;
a blank or missing `host` or `port` is written `-`. Probed: no host and no port (`- on port -`),
`host=127.0.0.1` without port (`127.0.0.1 on port -`), `host=` with `port=5432`
(`- on port 5432`), `port=99999`, `port=-1` and a closed port: all `503`.

**TCP-008 The port may be a service name.** Given an admin, when the XHR GET has
`test=telnet&host=db&port=postgresql`, then `200` with
`"The network address db on port postgresql responded successfully."` (the name is resolved through
the server's services database).

**TCP-009 Telnet does not trim the host.** Given an admin, when the XHR GET has
`test=telnet&host=%20db%20&port=5432`, then `503` with `"The network address  db  on port 5432 did not respond …"`
(two spaces each side), while the same host without spaces answers `200` (TCP-006). Open question 1.

**TCP-010 Ping of a host that answers gives 200.** Given an admin, when the XHR GET has
`test=ping&host=127.0.0.1`, then `200` with
`{"debug_status":"The network address 127.0.0.1 pinged successfully."}`; `host=%20127.0.0.1%20` also
answers `200`, its message keeping the spaces (`"The network address  127.0.0.1  pinged successfully."`).

**TCP-011 Ping that fails, or a host that is not a host, answers 503.** Given an admin, when the
XHR GET has `test=ping` and `host` is `no-such-host.invalid.`, missing (message `-`), `-c`, `-V`, or
`127.0.0.1; id`, then `503` with `"The network address <host> is not responding to ping."`: a host
starting with `-` is never passed to `ping` (it would be read as an option, `-V` exits 0), and the
host is one argv element, never a shell word (`127.0.0.1; id` runs nothing else).

**TCP-012 An unknown test answers 400.** Given an admin, when the XHR GET has no `test`, or
`test=traceroute`, `test=PING` (the match is case-sensitive) or `test[]=ping`, then `400` with
`{"debug_status":"The requested test does not exist among those available."}` (Italian:
`"Il test richiesto non esiste fra quelli disponibili."`), and nothing is probed.

**TCP-013 Array parameters do not raise.** Given an admin, when the XHR GET has
`test=ping&host[]=127.0.0.1` or `test=telnet&host=127.0.0.1&port[]=5432`, then `503` with the array
written into the message (`"The network address [\"127.0.0.1\"] is not responding to ping."`,
`"… on port [\"5432\"] did not respond …"`), not a 500.

**TCP-014 Messages follow the user's locale.** Given an admin whose `locale` is `it`, when the XHR
GET has `test=ping&host=127.0.0.1`, then `200` with
`{"debug_status":"L'indirizzo di rete 127.0.0.1 ha risposto correttamente al ping."}`.

**TCP-015 The server probes whatever an authorized user types.** Given an admin, when the XHR GET
names any host and port (an internal address, the database server, a customer's SQL Server), then the
**server** opens the TCP connection or sends the ping from its own network, with a timeout of 5 s per
probe (`10.255.255.1`, unroutable: telnet `503` after 5.01 s, ping `503` after 5.01 s); there is no
per-user limit, no allow-list and no log line of its own. Open questions 2 and 3.

## `ThecoreTcpDebug::Probe`

`ThecoreTcpDebug::Probe` (`lib/thecore_tcp_debug/probe.rb`), `module_function`: `tcp_open?(host, port)`
and `ping?(host)`, with `TIMEOUT = 5` seconds. Replaced net-ping in 3.1.0 (#1). Only caller: the root
action (TCP-006..TCP-011); no host or other ATOM calls it.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-016 | other | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` (through the action) |
| TCP-017 | security | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` (through the action) |
| TCP-018 | external integrations | proposed | none |

**TCP-016 `tcp_open?` is true only for a connection made within 5 s.** Given a listener on
`db:5432`, when `Probe.tcp_open?("db", "5432")`, then `true` (`Socket.tcp(host.to_s, port.to_s,
connect_timeout: 5)`, the socket closed at once); `tcp_open?("", "5432")`, `tcp_open?(nil, nil)`,
`tcp_open?("localhost", 22)` with nothing listening and `tcp_open?("10.255.255.1", 80)` (after 5.01 s)
are `false`: any `StandardError` (refused, unreachable, unresolvable, timeout, bad port) is `false`.

**TCP-017 `ping?` runs the system ping without a shell.** Given `host = "127.0.0.1"`, when
`Probe.ping?(host)`, then it runs `ping -c 1 -W 5 127.0.0.1` through `Open3.capture2e` with an argv
(never a shell) and answers the exit status (`true`); the host is stripped first; `nil`, `""`,
whitespace or a host starting with `-` answer `false` without running `ping`; `ping?("localhost")` is
`true`; `ping?("10.255.255.1")` is `false` after 5.01 s.

**TCP-018 A missing ping executable is a failed ping.** Given a server without `ping` on the `PATH`,
when `Probe.ping?("127.0.0.1")`, then `false` (`Errno::ENOENT`, a `SystemCallError`, is rescued), so
the console answers `503` "not responding to ping" rather than an error (read only). The deploy image
installs `iputils-ping` (thecore_devcontainer `Dockerfile.common:16`).

## TCP debug channel

The console's own Action Cable channel, `TcpDebugChannel` (`app/channels/tcp_debug_channel.rb`,
#3, maintainer decision of 2026-12-13 on thecore_backend_commons' BC-027), subscribed by
`app/assets/javascripts/main_tcp_debug.js`. `ApplicationCable::Channel` and the connection's
`current_user` come from the host (thecore_backend_commons' `CableConnectionConcern`; the Dummy app's
`test/dummy/app/channels/application_cable/`). No other subscriber exists in the hosts or ATOMs.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-001 | security | confirmed | `test/channels/tcp_debug_channel_test.rb` |
| TCP-002 | security | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-019 | other | proposed | none |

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

**TCP-019 Every admin's console sees every probe.** Given two admins with the console open, when
one of them runs a probe, then both subscriptions receive the broadcast (one room for all admins,
no per-user stream), and each console only writes it to the browser log (`TCP DEBUG`, TCP-024): the
answer shown on the page is the XHR's (read only).

## Form and client side

The page and its script: `app/views/rails_admin/main/tcp_debug.html.erb` (a host+port row with the
button `#telnet`, a host row with the button `#ping`, a `#response` area and a loader),
`app/assets/javascripts/main_tcp_debug.js` (loaded by thecore_ui_rails_admin's
`_controller_assets.html.erb` as `main_tcp_debug.js`), `app/assets/stylesheets/main_tcp_debug.scss`
(loader animation and layout, internal) and the translations `config/locales/{en,it}.thecore_tcp_debug.yml`.
Read only: the Dummy app has no asset pipeline and runs no browser; MyTask IMAS's system test opens
the page in Chrome.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-020 | other | proposed | none |
| TCP-021 | other | proposed | none |
| TCP-022 | security | proposed | none |
| TCP-023 | other | proposed | none |
| TCP-024 | other | proposed | none |
| TCP-025 | other | proposed | none |

**Open questions**

1. TCP-021, the script's URL is the literal string `"#{rails_admin.send('tcp_debug_path')}"` (a
   plain `.js` file, no ERB): the browser reads it as a fragment, so jQuery requests the page's own URL.
   It works only because the page is `/app/tcp_debug`. Options: (a) keep; **(b) ★ recommended**: read
   the URL from a `data-url` attribute the view writes with `rails_admin.tcp_debug_path` (same requests,
   no change for users); (c) request `window.location.pathname` explicitly.
2. TCP-022, the answer is written with jQuery `.html()`, and the message echoes the typed host
   unescaped: typing `<img src=x onerror=alert(1)>` runs script in the admin's own page (self-XSS; the
   JSON escapes `<` as `<`, which the browser decodes back). Options: (a) keep (only the admin
   who types it is affected); **(b) ★ recommended**: write the message with `.text()` (same visible text
   for every real host name).
3. TCP-023, an answer that is not the action's JSON (session expired: `401` with a plain-text body;
   a denial `302`; a `500`) makes `params["responseJSON"]["debug_status"]` throw a TypeError: the
   loader hides and the response area stays empty, with no message. Options: (a) keep;
   **(b) ★ recommended**: show the HTTP status and text (or a translated "request failed") when
   `responseJSON` has no `debug_status`; (c) reload the page on `401`.

**TCP-020 The form.** Given an admin on `/app/tcp_debug`, then the page has the inputs `#telnet-host`,
`#telnet-port` (placeholder `Host`, `Port`) with the button `#telnet` ("Run the test" / "Avvia il
test", label "TCP Port Test" / "Test di una porta TCP"), the input `#ping-host` with the button `#ping`
(label "Ping an address" / "Ping di un indirizzo"), an empty `#response` and a `.loader` hidden on
`turbo:load`; Enter in any of the three inputs clicks its row's button (read only).

**TCP-021 The button sends one XHR GET to the page's own URL.** Given the form, when the `#telnet`
button is clicked with `db` and `5432`, then the loader shows, `#response` empties, and jQuery sends
`GET <current page URL>?test=telnet&host=db&port=5432` with `X-Requested-With: XMLHttpRequest`
(`#ping` sends `test=ping&host=…` and no port, since `#ping-port` does not exist) (read only). Open
question 1.

**TCP-022 The answer is shown green or red as HTML.** Given the XHR answers `200`, then
`#response` shows `debug_status` with class `text-success`; any other status with a JSON
`debug_status` shows it with class `text-danger`; the text is inserted with `.html()`; the loader hides
in both cases (read only). Open question 2.

**TCP-023 A non-JSON answer leaves the area empty.** Given the XHR answers `401`
(`You need to sign in or sign up before continuing.`), `302` or `500`, then the script throws a
TypeError reading `responseJSON["debug_status"]`, `#response` stays empty and the loader hides (read
only). Open question 3.

**TCP-024 The script subscribes to the console's channel.** Given the page loads (`turbo:load`), then
the script creates a subscription to `TcpDebugChannel` on `App.cable` and only logs to the browser
console: `connected`, `rejected` ("admins only"), `disconnected`, and each received message whose
`topic` is `"tcp_debug"` (`TCP DEBUG`, data). A non-admin allowed by a role permission (TCP-003) gets
the answers from the XHR but the subscription rejected (read only). The subscription is created again
on every `turbo:load` of any RailsAdmin page that loads this script (read only: only this page loads it).

**TCP-025 The texts exist in English and Italian.** Given the locales `en` and `it`, then both define
`tcp_debug_telnet_ko`, `tcp_debug_telnet_ok`, `tcp_debug_ping_ko`, `tcp_debug_ping_ok`,
`ping_address`, `tcp_address_and_port`, `test_it`, `invalid_test` and
`admin.actions.tcp_debug.{breadcrumb,menu,title}`; the keys are top-level, not namespaced
(`I18n.t("tcp_debug_ping_ok", host: "h")` in `it` is `"L'indirizzo di rete h ha risposto correttamente al ping."`).

## Engine wiring

`lib/thecore_tcp_debug.rb` (requires `thecore_ui_rails_admin`, the engine and the Probe),
`ThecoreTcpDebug::Engine` (a plain non-isolated engine, no initializer of its own),
`config/initializers/after_initialize.rb`, `config/initializers/assets.rb`,
`config/initializers/add_to_db_migration.rb`, `db/seeds.rb` and the gemspec (`rails >= 8.1, < 8.2`,
`thecore_ui_rails_admin ~> 3.0`; `version.rb` internal).

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-026 | host contract | proposed | none |
| TCP-027 | host contract | proposed | existing, not id-named: `test/root_actions/tcp_debug_test.rb` (the route exists) |
| TCP-028 | other | proposed | none |
| TCP-029 | other | proposed | none |

**Open questions**

1. TCP-028, the gem has no `db/migrate`, yet `add_to_db_migration.rb` appends
   `<gem>/db/migrate` to the host's migration paths, and `db/seeds.rb` only prints
   `Seeding from Thecore TCP Debug`. Options: **(a) ★ recommended**: drop both files (nothing to migrate
   or seed; the empty path and the line in the seed output go away); (b) keep them as the generator's
   template for a future migration or seed.

**TCP-026 Requiring the gem loads RailsAdmin and the Probe.** Given a host whose bundle has
thecore_tcp_debug, when Bundler requires it, then `thecore_ui_rails_admin`, `ThecoreTcpDebug::Engine`
and `ThecoreTcpDebug::Probe` are loaded (read only).

**TCP-027 The root action is registered after boot.** Given the app booted, then
`lib/root_actions/tcp_debug.rb` was required in `after_initialize`, so `rails_admin.tcp_debug_path` is
`"/app/tcp_debug"` in the Dummy app and the action follows any action registered by the initializers.

**TCP-028 Empty migrations path and a seed that only prints.** Given the app booted, then
`Rails.application.config.paths["db/migrate"]` includes `<gem root>/db/migrate`, a folder the gem does
not ship; `thecore:db:seed` prints `Seeding from Thecore TCP Debug` and writes nothing. Open question 1.

**TCP-029 The page's assets are precompiled.** Given a host with Sprockets, then
`Rails.application.config.assets.precompile` includes `main_tcp_debug.js` and `main_tcp_debug.css`
(read only: the Dummy app has no asset pipeline).

## Optional integrations

Every guard on a constant outside the gemspec's dependency closure, classified at the ATOM test
standard adoption (#2, 2026-12-10) per thecore ADR 0014 and checked again by the full draft of
2026-12-13: there is none. The gem requires `thecore_ui_rails_admin` unconditionally and uses only
Rails (`ActionCable.server.broadcast`, the host's `ApplicationCable::Channel` and its connection's
`current_user`, a Rails/thecore_backend_commons host contract), Ruby's `Socket` and `Open3`, and the
system `ping` executable (`ThecoreTcpDebug::Probe.ping?` answers false when it is missing, TCP-018).
`current_user.respond_to?(:admin?)` (TCP-001) probes the host's user object for a method of
thecore_auth_commons' `User`, inside the closure: not an integration. `config/initializers/assets.rb`
writes `Rails.application.config.assets` unguarded (Sprockets, a host contract every RailsAdmin host
meets through thecore_ui_rails_admin, TCP-029). The script's `App.cable` and jQuery come from
thecore_ui_rails_admin's assets, inside the closure.

| guard | seam | kind | action |
| --- | --- | --- | --- |
