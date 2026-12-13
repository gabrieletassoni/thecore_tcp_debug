# frozen_string_literal: true

RailsAdmin::Config::Actions.add_action 'tcp_debug', :base, :root do
  show_in_sidebar true
  show_in_navigation false
  breadcrumb_parent [nil]
  member false
  collection false

  link_icon 'fas fa-heartbeat'

  http_methods [:get]
  controller do
    # Re-evaluated on every request. A non-XHR GET only renders the form.
    proc do
      if request.xhr?
        # A pasted value with spaces works the same way in both tests (#4); arrays stay as they are.
        host, port = params.values_at('host', 'port').map { |value| value.is_a?(String) ? value.strip : value }
        shown_host = host.presence || '-'
        shown_port = port.presence || '-'
        case params['test']
        # A blank host would be getaddrinfo's 0.0.0.0, the server itself (#14): refused before any probe.
        when ->(test) { %w[telnet ping].include?(test) && host.blank? }
          message, status = { debug_status: I18n.t('tcp_debug_host_required') }, 400
        when 'telnet'
          ok = ThecoreTcpDebug::Probe.tcp_open?(host, port)
          key = ok ? 'tcp_debug_telnet_ok' : 'tcp_debug_telnet_ko'
          message, status = { debug_status: I18n.t(key, host: shown_host, port: shown_port) }, (ok ? 200 : 503)
        when 'ping'
          ok = ThecoreTcpDebug::Probe.ping?(host)
          key = ok ? 'tcp_debug_ping_ok' : 'tcp_debug_ping_ko'
          message, status = { debug_status: I18n.t(key, host: shown_host) }, (ok ? 200 : 503)
        else
          message, status = { debug_status: I18n.t('invalid_test') }, 400
        end

        # Who probed what, and how it went (#5): values inspected, so a typed newline cannot forge a line.
        Rails.logger.info("[tcp_debug] user_id=#{current_user&.id} test=#{params['test'].inspect} " \
                          "host=#{host.inspect} port=#{port.inspect} status=#{status}")

        # The console's own admin-only room (#3), never thecore_backend_commons' shared "messages".
        TcpDebugChannel.broadcast_result(status: status, message: message)
        render json: message.to_json, status: status
      end
    end
  end
end
