# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'
require_relative '../support/tcp_debug_request_helpers'

# The tcp_debug root action: an admin's XHR GET makes the server try a TCP connection ("telnet") or
# a ping, and answers 200 when it works, 503 when it does not, 400 for an unknown test or a blank host.
class TcpDebugActionTest < ActionDispatch::IntegrationTest
  include TcpDebugRequestHelpers

  test 'TCP-006 telnet to a listening port answers 200' do
    sign_in_admin

    with_listener do |port|
      run_test(test: 'telnet', host: '127.0.0.1', port: port)

      assert_response :ok
      assert_equal({ 'debug_status' => "The network address 127.0.0.1 on port #{port} responded successfully." },
                   response.parsed_body)
    end
  end

  test 'TCP-007 telnet that does not connect answers 503, a blank port written -' do
    sign_in_admin
    port = closed_port
    cases = {
      { test: 'telnet', host: '127.0.0.1', port: port } => "127.0.0.1 on port #{port}",
      { test: 'telnet', host: '127.0.0.1' } => '127.0.0.1 on port -',
      { test: 'telnet', host: '127.0.0.1', port: '99999' } => '127.0.0.1 on port 99999',
      { test: 'telnet', host: '127.0.0.1', port: '-1' } => '127.0.0.1 on port -1'
    }

    cases.each do |params, shown|
      run_test(params)

      assert_response :service_unavailable
      assert_equal "The network address #{shown} did not respond before timeout, please check that it is online " \
                   'and the service on the indicated port is active.', debug_status
    end
  end

  # getaddrinfo reads a blank host as 0.0.0.0, the server itself (#14): a blank or missing host is refused
  # before any probe, so the answer never depends on what listens on the server.
  test 'TCP-007 a blank or missing host answers 400 host required in both tests, probing nothing' do
    sign_in_admin
    probes = []
    record = ->(*args, **) { probes << args }
    params = [{ test: 'telnet', host: '', port: '5432' }, { test: 'telnet', host: '  ', port: '5432' },
              { test: 'telnet', port: '5432' }, { test: 'telnet' }, { test: 'ping', host: '' }, { test: 'ping' }]

    Socket.stub(:tcp, record) do
      Open3.stub(:capture2e, record) do
        params.each do |param|
          run_test(param)

          assert_response :bad_request
          assert_equal 'Host required.', debug_status
        end
      end
    end
    assert_empty probes
  end

  # TCP-009, TCP-010 (#4): a pasted value with spaces works the same way in both rows of the form.
  test 'TCP-009 telnet strips the host and the port, in the probe and in the message' do
    sign_in_admin

    with_listener do |port|
      run_test(test: 'telnet', host: ' 127.0.0.1 ', port: " #{port} ")

      assert_response :ok
      assert_equal "The network address 127.0.0.1 on port #{port} responded successfully.", debug_status
    end
  end

  test 'TCP-010 ping of a host that answers gives 200, the message with the stripped host' do
    sign_in_admin

    ['127.0.0.1', ' 127.0.0.1 '].each do |host|
      run_test(test: 'ping', host: host)

      assert_response :ok
      assert_equal({ 'debug_status' => 'The network address 127.0.0.1 pinged successfully.' }, response.parsed_body)
    end
  end

  # The trailing dot keeps a resolver search domain from turning the name into a real host. `ping -V`
  # prints its version and exits 0: a host read as an option would look reachable.
  test 'TCP-011 a failed ping, or a host that is not a host, answers 503' do
    sign_in_admin
    hosts = { 'no-such-host.invalid.' => 'no-such-host.invalid.', '-c' => '-c', '-V' => '-V',
              '127.0.0.1; id' => '127.0.0.1; id' }

    hosts.each do |host, shown|
      run_test({ test: 'ping', host: host }.compact)

      assert_response :service_unavailable
      assert_equal "The network address #{shown} is not responding to ping.", debug_status
    end
  end

  test 'TCP-012 an unknown test answers 400 and probes nothing' do
    sign_in_admin

    [{}, { test: 'traceroute' }, { test: 'PING' }, { test: ['ping'] }].each do |params|
      run_test(params.merge(host: '127.0.0.1'))

      assert_response :bad_request
      assert_equal 'The requested test does not exist among those available.', debug_status
    end
  end

  test 'TCP-012 the unknown-test message in Italian' do
    sign_in_admin(locale: 'it')

    run_test(test: 'traceroute')

    assert_equal 'Il test richiesto non esiste fra quelli disponibili.', debug_status
  end

  test 'TCP-013 array parameters answer 503, not 500' do
    sign_in_admin

    run_test(test: 'ping', host: ['127.0.0.1'])
    assert_response :service_unavailable
    assert_equal 'The network address ["127.0.0.1"] is not responding to ping.', debug_status

    run_test(test: 'telnet', host: '127.0.0.1', port: ['5432'])
    assert_response :service_unavailable
    assert_includes debug_status, 'on port ["5432"] did not respond'
  end

  test 'TCP-014 messages follow the user locale' do
    sign_in_admin(locale: 'it')

    run_test(test: 'ping', host: '127.0.0.1')

    assert_equal({ 'debug_status' => "L'indirizzo di rete 127.0.0.1 ha risposto correttamente al ping." },
                 response.parsed_body)
    run_test(test: 'telnet', host: '', port: '5432')
    assert_equal 'Host obbligatorio.', debug_status
  end
end
