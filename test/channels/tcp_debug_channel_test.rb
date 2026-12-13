# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'

# The TCP debug console's own channel (#3): only an admin may subscribe, whatever
# thecore_backend_commons' action_cable.broadcast_record_changes holds.
class TcpDebugChannelTest < ActionCable::Channel::TestCase
  tests TcpDebugChannel

  def user(admin:)
    User.create!(email: "#{admin ? 'admin' : 'user'}@example.com", password: 'Sup3r$ecret',
                 password_confirmation: 'Sup3r$ecret', admin: admin)
  end

  test 'TCP-001 an admin subscribes and streams the tcp_debug room' do
    stub_connection current_user: user(admin: true)

    subscribe

    assert subscription.confirmed?
    assert_has_stream 'tcp_debug'
  end

  test 'TCP-001 a user who is not an admin is rejected' do
    stub_connection current_user: user(admin: false)

    subscribe

    assert subscription.rejected?
  end

  test 'TCP-001 a connection without a user is rejected' do
    stub_connection current_user: nil

    subscribe

    assert subscription.rejected?
  end
end
