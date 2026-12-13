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
end
