# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'

# The tcp_debug root action: an admin's XHR GET makes the server try a TCP connection ("telnet") or
# a ping, and answers 200 when it works, 503 when it does not, 400 for an unknown test.
class TcpDebugActionTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionCable::TestHelper

  setup do
    sign_in User.create!(email: 'admin@example.com', password: 'Sup3r$ecret', password_confirmation: 'Sup3r$ecret',
                         admin: true)
  end

  def run_test(params)
    get rails_admin.tcp_debug_path, params: params, xhr: true
  end

  test 'telnet to a listening port answers 200' do
    server = TCPServer.new('127.0.0.1', 0)
    port = server.addr[1]

    run_test(test: 'telnet', host: '127.0.0.1', port: port)

    assert_response :ok
    assert_equal({ 'debug_status' => "The network address 127.0.0.1 on port #{port} responded successfully." },
                 response.parsed_body)
  ensure
    server&.close
  end

  test 'telnet to a port nobody listens on answers 503' do
    server = TCPServer.new('127.0.0.1', 0)
    port = server.addr[1]
    server.close

    run_test(test: 'telnet', host: '127.0.0.1', port: port)

    assert_response :service_unavailable
  end

  test 'ping of a host that answers gives 200' do
    run_test(test: 'ping', host: '127.0.0.1')

    assert_response :ok
    assert_equal({ 'debug_status' => 'The network address 127.0.0.1 pinged successfully.' }, response.parsed_body)
  end

  # The trailing dot keeps a resolver search domain from turning the name into a real host.
  test 'ping of a host that does not resolve answers 503' do
    run_test(test: 'ping', host: 'no-such-host.invalid.')

    assert_response :service_unavailable
    assert_equal({ 'debug_status' => 'The network address no-such-host.invalid. is not responding to ping.' },
                 response.parsed_body)
  end

  # `ping -V` prints its version and exits 0: a host read as an option would look reachable.
  test 'ping of a host that starts with a dash is refused with 503' do
    run_test(test: 'ping', host: '-V')

    assert_response :service_unavailable
  end

  test 'an unknown test answers 400' do
    run_test(test: 'traceroute', host: '127.0.0.1')

    assert_response :bad_request
    assert_equal({ 'debug_status' => 'The requested test does not exist among those available.' }, response.parsed_body)
  end

  # TCP-002: the result goes to the console's own admin-only room, never to thecore_backend_commons'
  # shared "messages" room (#3).
  test 'TCP-002 the result is broadcast to the tcp_debug room only' do
    unknown = 'The requested test does not exist among those available.'
    expected = { topic: 'tcp_debug', status: 400, message: { debug_status: unknown } }

    assert_broadcast_on('tcp_debug', expected) do
      assert_no_broadcasts('messages') { run_test(test: 'traceroute', host: '127.0.0.1') }
    end
  end

  # TCP-009, TCP-010 (#4): a pasted value with spaces works the same way in both rows of the form.
  test 'TCP-009 telnet strips the host and the port, in the probe and in the message' do
    server = TCPServer.new('127.0.0.1', 0)
    port = server.addr[1]

    run_test(test: 'telnet', host: ' 127.0.0.1 ', port: " #{port} ")

    assert_response :ok
    assert_equal({ 'debug_status' => "The network address 127.0.0.1 on port #{port} responded successfully." },
                 response.parsed_body)
  ensure
    server&.close
  end

  test 'TCP-010 ping of a host that answers gives 200, the message with the stripped host' do
    run_test(test: 'ping', host: ' 127.0.0.1 ')

    assert_response :ok
    assert_equal({ 'debug_status' => 'The network address 127.0.0.1 pinged successfully.' }, response.parsed_body)
  end
end
