# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'
require_relative '../support/tcp_debug_request_helpers'

# Who reaches the tcp_debug root action, how it is registered, and what each answer leaves behind
# (the log line, the console's broadcast).
class TcpDebugAccessTest < ActionDispatch::IntegrationTest
  include TcpDebugRequestHelpers

  test 'TCP-003 a signed-in user who is not an admin is sent back to the dashboard and nothing is probed' do
    sign_in create_user('user@example.com', admin: false)

    assert_no_broadcasts('tcp_debug') { run_test(test: 'ping', host: '127.0.0.1') }

    assert_response :found
    assert_equal 'http://www.example.com/app/', response.location
    assert_not Ability.new(User.find_by(email: 'user@example.com')).can?(:tcp_debug, nil)
  end

  test 'TCP-003 no session answers 401' do
    assert_no_broadcasts('tcp_debug') { run_test(test: 'ping', host: '127.0.0.1') }

    assert_response :unauthorized
    assert_equal 'You need to sign in or sign up before continuing.', response.body
  end

  test 'TCP-003 an admin gets the probe answer' do
    sign_in_admin

    run_test(test: 'ping', host: '127.0.0.1')

    assert_response :ok
  end

  test 'TCP-004 a GET-only root action in the sidebar' do
    action = RailsAdmin::Config::Actions.find(:tcp_debug)

    assert_equal [:get], action.http_methods
    assert action.show_in_sidebar
    assert_not action.show_in_navigation
    assert_equal 'fas fa-heartbeat', action.link_icon
    assert_equal :tcp_debug, action.authorization_key
    assert_equal 'tcp_debug', action.route_fragment
    assert_equal :tcp_debug, RailsAdmin::Config::Actions.all(:root).map(&:key).last
    assert_equal 'Network Debug', I18n.t('admin.actions.tcp_debug.menu', locale: :en)
    assert_equal 'Debug di Rete', I18n.t('admin.actions.tcp_debug.title', locale: :it)
  end

  test 'TCP-004 PUT and DELETE are not routed' do
    sign_in_admin

    put rails_admin.tcp_debug_path, xhr: true
    assert_response :not_found
    delete rails_admin.tcp_debug_path, xhr: true
    assert_response :not_found
  end

  # TCP-015 (#5): one log line per XHR answer says who probed what, and how it went.
  test 'TCP-015 each answer writes one log line with the user, the test, the host, the port and the outcome' do
    sign_in_admin
    io = StringIO.new
    logger = ActiveSupport::Logger.new(io)
    Rails.logger.broadcast_to(logger)

    run_test(test: 'ping', host: "127.0.0.1\nforged")
    run_test(test: 'traceroute', host: '127.0.0.1', port: '22')

    lines = io.string.lines.grep(/\[tcp_debug\]/).map(&:chomp)
    assert_equal [%([tcp_debug] user_id=#{@admin.id} test="ping" host="127.0.0.1\\nforged" port=nil status=503),
                  %([tcp_debug] user_id=#{@admin.id} test="traceroute" host="127.0.0.1" port="22" status=400)], lines
  ensure
    Rails.logger.stop_broadcasting_to(logger)
  end

  # TCP-002: the result goes to the console's own admin-only room, never to thecore_backend_commons'
  # shared "messages" room (#3).
  test 'TCP-002 the result is broadcast to the tcp_debug room only' do
    sign_in_admin
    unknown = 'The requested test does not exist among those available.'
    expected = { topic: 'tcp_debug', status: 400, message: { debug_status: unknown } }

    assert_broadcast_on('tcp_debug', expected) do
      assert_no_broadcasts('messages') { run_test(test: 'traceroute', host: '127.0.0.1') }
    end
  end
end
