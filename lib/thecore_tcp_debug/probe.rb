# frozen_string_literal: true

require 'socket'
require 'open3'

module ThecoreTcpDebug
  # The two network checks of the tcp_debug root action, run from the server.
  module Probe
    TIMEOUT = 5 # seconds

    module_function

    # true when +host+ resolves and accepts a TCP connection on +port+, each step within TIMEOUT (#6).
    # A blank host is never probed: getaddrinfo reads "" as 0.0.0.0, the server itself (#14).
    def tcp_open?(host, port)
      return false if host.to_s.strip.empty?

      Socket.tcp(host.to_s, port.to_s, connect_timeout: TIMEOUT, resolv_timeout: TIMEOUT) { true }
    rescue StandardError
      false
    end

    # true when +host+ answers one ICMP echo within TIMEOUT. Runs the system `ping` (as net-ping's
    # External did, thecore_tcp_debug#1) without a shell; a host starting with "-" would be read as
    # a ping option, so it is refused.
    def ping?(host)
      host = host.to_s.strip
      return false if host.empty? || host.start_with?('-')

      _output, status = Open3.capture2e('ping', '-c', '1', '-W', TIMEOUT.to_s, host)
      status.success?
    rescue SystemCallError
      false
    end
  end
end
