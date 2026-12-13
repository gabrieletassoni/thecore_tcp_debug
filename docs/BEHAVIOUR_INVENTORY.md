# Behaviour inventory: thecore_tcp_debug

- **ATOM**: thecore_tcp_debug, release line 3 (3.3.1)
- **Last full audit**: 2026-12-13 (every seam confirmed by the maintainer)
- **Seams**: [tcp_debug root action](#tcp_debug-root-action) · [`ThecoreTcpDebug::Probe`](#thecoretcpdebugprobe) · [TCP debug channel](#tcp-debug-channel) · [Form and client side](#form-and-client-side) · [Engine wiring](#engine-wiring)

The functional description of this ATOM and its test backlog (thecore ADR 0013). Entries are
drafted and confirmed seam by seam with the `behaviour-inventory` skill (thecore-skills plugin);
only `confirmed` entries drive `/tdd`, and test names start with the entry id (prefix `TCP-`). Inventory, tests and code change in the same commit.

Every shipped file belongs to one seam: `lib/root_actions/tcp_debug.rb` (root action);
`lib/thecore_tcp_debug/probe.rb` (Probe); `app/channels/tcp_debug_channel.rb` (channel);
`app/views/rails_admin/main/tcp_debug.html.erb`, `app/assets/javascripts/main_tcp_debug.js`,
`app/assets/stylesheets/main_tcp_debug.scss` and `config/locales/*.yml` (form and client side);
`lib/thecore_tcp_debug.rb`, `lib/thecore_tcp_debug/engine.rb`, `lib/thecore_tcp_debug/version.rb`,
`config/initializers/{after_initialize,assets}.rb` (engine wiring).

Values below come from probes in the Dummy app on PostgreSQL on 2026-12-13 (scratch database
`probe_tcp_debug_s4`, a scratch test deleted afterwards, output kept outside the repo), with rails
8.1.4.1, rails_admin 3.3.1, thecore_ui_rails_admin 3.13.0, thecore_auth_commons 3.17.0,
thecore_backend_commons 3.18.0, cancancan 3.7.1, devise 5.0.4. The Dummy app's `Ability` includes
thecore_auth_commons' `ThecoreAuthCommonsCanCanCanConcern`, so authorization is the hosts' real one.
The Dummy app has no asset pipeline (RailsAdmin's default `asset_source` raises `Unknown asset_source:
invalid`), so the page tests switch it to `:webpack`, which writes plain tags, and render the page
(since 3.3.0, `test/root_actions/tcp_debug_page_test.rb`); no test runs a browser.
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
| TCP-003 | security | confirmed | `test/root_actions/tcp_debug_access_test.rb` |
| TCP-004 | host contract | confirmed | `test/root_actions/tcp_debug_access_test.rb` |
| TCP-005 | other | confirmed | `test/root_actions/tcp_debug_page_test.rb` |
| TCP-006 | host contract | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-007 | host contract | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-008 | other | confirmed | none |
| TCP-009 | other | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-010 | host contract | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-011 | security | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-012 | host contract | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-013 | other | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-014 | other | confirmed | `test/root_actions/tcp_debug_test.rb` |
| TCP-015 | security | confirmed | `test/root_actions/tcp_debug_access_test.rb` |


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
and no broadcast happen (the controller block answers only inside `if request.xhr?`; MyTask
IMAS's system test also checks the page renders).

**TCP-006 Telnet to an open port answers 200.** Given an admin and a host that accepts TCP
connections on the port (the Dummy's `db:5432`), when the XHR GET has `test=telnet&host=db&port=5432`,
then `200` with `{"debug_status":"The network address db on port 5432 responded successfully."}`.

**TCP-007 Telnet that does not connect answers 503; a blank host answers 400.** Given an admin, when
the XHR GET has `test=telnet` and the connection is refused, times out or cannot be attempted, then
`503` with
`{"debug_status":"The network address <host> on port <port> did not respond before timeout, please check that it is online and the service on the indicated port is active."}`;
a blank or missing `port` is written `-`. Probed: `host=127.0.0.1` without port (`127.0.0.1 on port
-`), `port=99999`, `port=-1` and a closed port: all `503`. When `host` is missing, empty or only
spaces (`test=telnet` alone, `host=&port=5432`, `host=%20%20&port=5432`, `port=5432` without host),
in either test (`test=ping` with no or an empty host too), then `400` with
`{"debug_status":"Host required."}` (Italian `"Host obbligatorio."`, key `tcp_debug_host_required`)
and nothing is probed (neither `Socket.tcp` nor `ping` runs), so the answer never depends on what
listens on the server. Fixed in 3.3.1 (#14): before it, a blank host reached `Socket.tcp("", port)`,
which getaddrinfo reads as `0.0.0.0`, the server itself: `host=&port=5432` answered `200` "The network
address - on port 5432 responded successfully." on a server with something listening on 5432 (the CI
runner's PostgreSQL) and `503` elsewhere; a ping with no host answered `503` "The network address - is
not responding to ping.".

**TCP-008 The port may be a service name.** Given an admin, when the XHR GET has
`test=telnet&host=db&port=postgresql`, then `200` with
`"The network address db on port postgresql responded successfully."` (the name is resolved through
the server's services database).

**TCP-009 Both tests strip the host and the port.** Given an admin, when the XHR GET has
`test=telnet&host=%20127.0.0.1%20&port=%20<port>%20` and `127.0.0.1` listens on `<port>`, then `200`
with `"The network address 127.0.0.1 on port <port> responded successfully."`: String `host` and
`port` values are stripped before the probe and in the message (arrays stay as they are, TCP-013).
Fixed in 3.3.0 (#4): before it, telnet passed the host untouched (`" db "` answered `503`) and both
messages echoed the untrimmed value.

**TCP-010 Ping of a host that answers gives 200.** Given an admin, when the XHR GET has
`test=ping&host=127.0.0.1` or `host=%20127.0.0.1%20`, then `200` with
`{"debug_status":"The network address 127.0.0.1 pinged successfully."}`. Fixed in 3.3.0 (#4): before
it, the message kept the spaces of a padded host (`"The network address  127.0.0.1  pinged successfully."`).

**TCP-011 Ping that fails, or a host that is not a host, answers 503.** Given an admin, when the
XHR GET has `test=ping` and `host` is `no-such-host.invalid.`, `-c`, `-V`, or `127.0.0.1; id`, then
`503` with `"The network address <host> is not responding to ping."`: a host starting with `-` is
never passed to `ping` (it would be read as an option, `-V` exits 0), and the host is one argv
element, never a shell word (`127.0.0.1; id` runs nothing else). A missing or blank host answers
`400` "Host required." (TCP-007). Fixed in 3.3.1 (#14): before it, a missing host answered `503` with
the host written `-`.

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

**TCP-015 The server probes whatever an authorized user types, and logs it.** Given an admin, when the
XHR GET names any host and port (an internal address, the database server, a customer's SQL Server),
then the **server** opens the TCP connection or sends the ping from its own network, with a timeout of
5 s per step (`10.255.255.1`, unroutable: telnet `503` after 5.01 s, ping `503` after 5.01 s; name
resolution for telnet also within 5 s, TCP-016); there is no per-user limit and no allow-list, and
every XHR answer (a probe or an unknown test) writes one info line
`[tcp_debug] user_id=<id> test="ping" host="127.0.0.1\nforged" port=nil status=503` (values
inspected, so a typed newline cannot forge a line). Fixed in 3.3.0 (#5, #6): before it, no log line of
its own recorded who probed what, and name resolution was not under the timeout.

## `ThecoreTcpDebug::Probe`

`ThecoreTcpDebug::Probe` (`lib/thecore_tcp_debug/probe.rb`), `module_function`: `tcp_open?(host, port)`
and `ping?(host)`, with `TIMEOUT = 5` seconds. Replaced net-ping in 3.1.0 (#1). Only caller: the root
action (TCP-006..TCP-011); no host or other ATOM calls it.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-016 | other | confirmed | `test/probe_test.rb` |
| TCP-017 | security | confirmed | `test/probe_test.rb` |
| TCP-018 | external integrations | confirmed | `test/probe_test.rb` |

**TCP-016 `tcp_open?` is true only for a connection made within 5 s.** Given a listener on
`db:5432`, when `Probe.tcp_open?("db", 5432)`, then `true` (`Socket.tcp("db", "5432",
connect_timeout: 5, resolv_timeout: 5)`, the socket closed at once); `tcp_open?("127.0.0.1", <a port
nobody listens on locally>)`, `tcp_open?("localhost", 22)` with nothing listening and
`tcp_open?("10.255.255.1", 80)` (after 5.01 s) are `false`: any `StandardError` (refused, unreachable,
unresolvable, timeout, bad port) is `false`. A `nil`, empty or whitespace host is `false` without
calling `Socket.tcp`, as `ping?` does (TCP-017). Fixed in 3.3.0 (#6): before it, `Socket.tcp` had no
`resolv_timeout`, so a slow DNS could hold the thread past 5 s. Fixed in 3.3.1 (#14): before it, a
blank host was passed to `Socket.tcp`, which getaddrinfo reads as `0.0.0.0` (the server itself), so
`tcp_open?("", port)` was `true` when something listened on that port locally.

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
| TCP-002 | security | confirmed | `test/root_actions/tcp_debug_access_test.rb` |
| TCP-019 | other | confirmed | none |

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
The page is rendered by `test/root_actions/tcp_debug_page_test.rb` (RailsAdmin `asset_source`
`:webpack` there); the script runs in no test browser, so its contract with the page is checked on
its source; MyTask IMAS's system test opens the page in Chrome.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-020 | other | confirmed | `test/root_actions/tcp_debug_page_test.rb` |
| TCP-021 | other | confirmed | `test/root_actions/tcp_debug_page_test.rb` |
| TCP-022 | security | confirmed | `test/root_actions/tcp_debug_page_test.rb` |
| TCP-023 | other | confirmed | `test/root_actions/tcp_debug_page_test.rb` |
| TCP-024 | other | confirmed | none |
| TCP-025 | other | confirmed | `test/root_actions/tcp_debug_page_test.rb` |


**TCP-020 The form.** Given an admin on `/app/tcp_debug`, then the page has the inputs `#telnet-host`,
`#telnet-port` (placeholder `Host`, `Port`) with the button `#telnet` ("Run the test" / "Avvia il
test", label "TCP Port Test" / "Test di una porta TCP"), the input `#ping-host` with the button `#ping`
(label "Ping an address" / "Ping di un indirizzo"), an empty `#response` and a `.loader` hidden on
`turbo:load`; Enter in any of the three inputs clicks its row's button (the script's part read only).

**TCP-021 The button sends one XHR GET to the action's URL written by the page.** Given the form, whose
`#tcp-debug` wrapper has `data-url="/app/tcp_debug"` (`rails_admin.tcp_debug_path`), when the
`#telnet` button is clicked with `db` and `5432`, then the loader shows, `#response` empties, and
jQuery sends `GET /app/tcp_debug?test=telnet&host=db&port=5432` with `X-Requested-With: XMLHttpRequest`
(`#ping` sends `test=ping&host=…` and an empty port, since `#ping-port` does not exist) (the request
itself read only: no browser in the Dummy app). Fixed in 3.3.0 (#7): before it, the script passed the
literal string `"#{rails_admin.send('tcp_debug_path')}"` (a plain `.js` file), which the browser read
as a fragment of the page's own URL.

**TCP-022 The answer is shown green or red as text.** Given the XHR answers `200` with a JSON
`debug_status`, then `#response` shows it with class `text-success`; any other status with a JSON
`debug_status` shows it with class `text-danger`; the message is inserted with `.text()`, so a typed
`<img src=x onerror=alert(1)>` is shown, not run; the loader hides in both cases. Fixed in 3.3.0 (#8):
before it, the message was inserted with `.html()` (self-XSS).

**TCP-023 An answer without `debug_status` shows "request failed".** Given the XHR answers `401`
(`You need to sign in or sign up before continuing.`), a denial followed to an HTML page, or a `500`,
then `#response` shows the page's `data-request-failed` text (`Request failed` / `Richiesta fallita`,
key `tcp_debug_request_failed`) followed by ` (HTTP <status>)` (nothing when the status is `0`, a
network error) in red, and the loader hides. Fixed in 3.3.0 (#9): before it, the script threw a
TypeError and `#response` stayed empty.

**TCP-024 The script subscribes to the console's channel.** Given the page loads (`turbo:load`), then
the script creates a subscription to `TcpDebugChannel` on `App.cable` and only logs to the browser
console: `connected`, `rejected` ("admins only"), `disconnected`, and each received message whose
`topic` is `"tcp_debug"` (`TCP DEBUG`, data). A non-admin allowed by a role permission (TCP-003) gets
the answers from the XHR but the subscription rejected (read only). The subscription is created again
on every `turbo:load` of any RailsAdmin page that loads this script (read only: only this page loads it).

**TCP-025 The texts exist in English and Italian.** Given the locales `en` and `it`, then both define
`tcp_debug_telnet_ko`, `tcp_debug_telnet_ok`, `tcp_debug_ping_ko`, `tcp_debug_ping_ok`,
`tcp_debug_request_failed` (since 3.3.0, TCP-023), `tcp_debug_host_required` (since 3.3.1, TCP-007),
`ping_address`, `tcp_address_and_port`, `test_it`,
`invalid_test` and
`admin.actions.tcp_debug.{breadcrumb,menu,title}`; the keys are top-level, not namespaced
(`I18n.t("tcp_debug_ping_ok", host: "h")` in `it` is `"L'indirizzo di rete h ha risposto correttamente al ping."`).

## Engine wiring

`lib/thecore_tcp_debug.rb` (requires `thecore_ui_rails_admin`, the engine and the Probe),
`ThecoreTcpDebug::Engine` (a plain non-isolated engine, no initializer of its own),
`config/initializers/after_initialize.rb`, `config/initializers/assets.rb`,
and the gemspec (`rails >= 8.1, < 8.2`, `thecore_ui_rails_admin ~> 3.0`; `version.rb` internal).
Removed in 3.3.0 (#10): `config/initializers/add_to_db_migration.rb` (it added `<gem>/db/migrate`, a
folder the gem never shipped, to the host's migration paths) and `db/seeds.rb` (it only printed
`Seeding from Thecore TCP Debug`); their entry TCP-028 is deleted and its id is not reused.

| id | risk | status | test |
| --- | --- | --- | --- |
| TCP-026 | host contract | confirmed | `test/engine_wiring_test.rb` |
| TCP-027 | host contract | confirmed | `test/engine_wiring_test.rb` |
| TCP-029 | other | confirmed | none |


**TCP-026 Requiring the gem loads RailsAdmin and the Probe.** Given a host whose bundle has
thecore_tcp_debug, when Bundler requires it, then `thecore_ui_rails_admin`, `ThecoreTcpDebug::Engine`
and `ThecoreTcpDebug::Probe` are loaded (read only).

**TCP-027 The root action is registered after boot.** Given the app booted, then
`lib/root_actions/tcp_debug.rb` was required in `after_initialize`, so `rails_admin.tcp_debug_path` is
`"/app/tcp_debug"` in the Dummy app and the action follows any action registered by the initializers.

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
