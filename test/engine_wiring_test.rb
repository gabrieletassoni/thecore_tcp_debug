# frozen_string_literal: true

require 'test_helper'

# What requiring the gem and booting the app give the host.
class EngineWiringTest < ActionDispatch::IntegrationTest
  test 'TCP-026 requiring the gem loads RailsAdmin, the engine and the Probe' do
    assert defined?(ThecoreUiRailsAdmin)
    assert defined?(RailsAdmin::Config::Actions)
    assert_includes Rails.application.railties.map(&:class), ThecoreTcpDebug::Engine
    assert_respond_to ThecoreTcpDebug::Probe, :tcp_open?
    assert_respond_to ThecoreTcpDebug::Probe, :ping?
  end

  test 'TCP-027 the root action is registered after boot, after the actions of the initializers' do
    assert_equal '/app/tcp_debug', rails_admin.tcp_debug_path
    assert_equal :tcp_debug, RailsAdmin::Config::Actions.all(:root).map(&:key).last
  end
end
