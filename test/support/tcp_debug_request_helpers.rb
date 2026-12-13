# frozen_string_literal: true

# Requests to the tcp_debug root action as a signed-in user, shared by the action's tests.
module TcpDebugRequestHelpers
  extend ActiveSupport::Concern

  included do
    include Devise::Test::IntegrationHelpers
    include ActionCable::TestHelper

    # RailsAdmin's set_locale sets the thread's I18n.locale from the signed-in user.
    teardown { I18n.locale = I18n.default_locale } # rubocop:disable Rails/I18nLocaleAssignment
  end

  PASSWORD = 'Sup3r$ecret'

  def create_user(email, admin:, locale: 'en')
    User.create!(email: email, password: PASSWORD, password_confirmation: PASSWORD, admin: admin, locale: locale)
  end

  def sign_in_admin(locale: 'en')
    @admin = create_user('admin@example.com', admin: true, locale: locale)
    sign_in @admin
  end

  def run_test(params)
    get rails_admin.tcp_debug_path, params: params, xhr: true
  end

  def debug_status
    response.parsed_body['debug_status']
  end

  # A port on 127.0.0.1 that nobody listens on.
  def closed_port
    server = TCPServer.new('127.0.0.1', 0)
    server.addr[1]
  ensure
    server&.close
  end

  def with_listener
    server = TCPServer.new('127.0.0.1', 0)
    yield server.addr[1]
  ensure
    server&.close
  end
end
