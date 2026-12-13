# frozen_string_literal: true

require 'test_helper'
require 'minitest/mock'

# ThecoreTcpDebug::Probe: the two network checks the tcp_debug root action runs from the server.
class ProbeTest < ActiveSupport::TestCase
  Probe = ThecoreTcpDebug::Probe

  # TCP-016 (#6): name resolution is under a timeout too, so a slow DNS cannot hold a web thread.
  test 'TCP-016 tcp_open? connects with a 5 s connect and resolve timeout' do
    calls = []
    fake = lambda do |host, port, **options, &block|
      calls << [host, port, options]
      block&.call
    end

    Socket.stub(:tcp, fake) { assert Probe.tcp_open?('db', 5432) }

    assert_equal [['db', '5432', { connect_timeout: 5, resolv_timeout: 5 }]], calls
  end

  test 'TCP-016 tcp_open? is false for a blank host, a closed port or a bad port' do
    server = TCPServer.new('127.0.0.1', 0)
    port = server.addr[1]
    server.close

    assert_not Probe.tcp_open?('', port)
    assert_not Probe.tcp_open?(nil, nil)
    assert_not Probe.tcp_open?('127.0.0.1', port)
    assert_not Probe.tcp_open?('127.0.0.1', 99_999)
  end

  # TCP-016 (#14): getaddrinfo reads "" as 0.0.0.0, the server itself, so a blank host is never probed.
  test 'TCP-016 tcp_open? is false for a blank host without connecting' do
    calls = []
    Socket.stub(:tcp, ->(*args, **) { calls << args }) do
      [nil, '', '  '].each { |host| assert_not Probe.tcp_open?(host, 5432) }
    end

    assert_empty calls
  end

  test 'TCP-017 ping? runs the system ping with an argv, never a shell, and strips the host' do
    calls = []
    fake = lambda do |*argv|
      calls << argv
      ['', Struct.new(:success?).new(true)]
    end

    Open3.stub(:capture2e, fake) { assert Probe.ping?(' 127.0.0.1; id ') }

    assert_equal [['ping', '-c', '1', '-W', '5', '127.0.0.1; id']], calls
  end

  test 'TCP-017 ping? refuses a blank host or one starting with a dash without running ping' do
    Open3.stub(:capture2e, ->(*) { flunk 'ping must not run' }) do
      [nil, '', '   ', '-V', ' -c'].each { |host| assert_not Probe.ping?(host), host.inspect }
    end
  end

  test 'TCP-017 ping? answers the exit status of the real ping' do
    assert Probe.ping?('127.0.0.1')
    assert_not Probe.ping?('no-such-host.invalid.')
  end

  test 'TCP-018 a missing ping executable is a failed ping' do
    Open3.stub(:capture2e, ->(*) { raise Errno::ENOENT, 'ping' }) { assert_not Probe.ping?('127.0.0.1') }
  end
end
