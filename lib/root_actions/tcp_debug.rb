RailsAdmin::Config::Actions.add_action "tcp_debug", :base, :root do
    show_in_sidebar true
    show_in_navigation false
    breadcrumb_parent [nil]
    # This ensures the action only shows up for Users
    # visible? authorized?
    # Not a member action
    member false
    # Not a colleciton action
    collection false
    
    link_icon 'fas fa-heartbeat'
    
    http_methods [:get]
    # Adding the controller which is needed to compute calls from the ui
    controller do
        proc do # This is needed because we need that this code is re-evaluated each time is called
            if request.xhr?
                case params["test"]
                when "telnet"
                    port_is_open = ThecoreTcpDebug::Probe.tcp_open?(params["host"], params["port"])
                    message, status = { debug_status: I18n.t("tcp_debug_telnet_ko", host: params["host"].presence || "-", port: params["port"].presence || "-") }, 503
                    message, status = { debug_status: I18n.t("tcp_debug_telnet_ok", host: params["host"].presence || "-", port: params["port"].presence || "-") }, 200 if port_is_open
                when "ping"
                    message, status = { debug_status: I18n.t("tcp_debug_ping_ko", host: params["host"].presence || "-") }, 503
                    message, status = { debug_status: I18n.t("tcp_debug_ping_ok", host: params["host"].presence || "-") }, 200 if ThecoreTcpDebug::Probe.ping?(params["host"])
                else
                    message, status = { debug_status: I18n.t("invalid_test", host: params["host"]) }, 400
                end

                # The console's own admin-only room (#3), never thecore_backend_commons' shared "messages".
                TcpDebugChannel.broadcast_result(status: status, message: message)
                render json: message.to_json, status: status  
            end
        end
    end
end