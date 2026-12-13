# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'

# The tcp_debug page (non-XHR GET) and its script. The Dummy app runs no browser: the page is
# rendered here, and the script's contract with it is read from the file.
class TcpDebugPageTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  SCRIPT = File.read(File.expand_path('../../app/assets/javascripts/main_tcp_debug.js', __dir__))

  # The Dummy app has no asset pipeline: RailsAdmin's :webpack source only writes plain tags.
  setup do
    @asset_source = RailsAdmin.config.asset_source
    RailsAdmin.config.asset_source = :webpack
    sign_in User.create!(email: 'admin@example.com', password: 'Sup3r$ecret', password_confirmation: 'Sup3r$ecret',
                         admin: true)
  end

  teardown { RailsAdmin.config.asset_source = @asset_source }

  def console
    get rails_admin.tcp_debug_path
    assert_response :ok
    Nokogiri::HTML(response.body).at_css('#tcp-debug')
  end

  # TCP-021 (#7): the URL comes from the page, not from a literal string in a plain .js file.
  test 'TCP-021 the page carries the action URL and the script requests it' do
    assert_equal '/app/tcp_debug', console['data-url']
    assert_includes SCRIPT, '$.get($("#tcp-debug").data("url"), {'
    refute_includes SCRIPT, '#{'
  end

  # TCP-022 (#8): the message echoes what the admin typed, so it is never parsed as HTML.
  test 'TCP-022 the script writes the answer as text, never as HTML' do
    assert_includes SCRIPT, '$("#response").text(message)'
    refute_match(/\.html\(/, SCRIPT)
  end

  # TCP-023 (#9): an answer without debug_status shows a translated "request failed" and the status.
  test 'TCP-023 the page carries the request-failed text and the script shows it with the HTTP status' do
    assert_equal 'Request failed', console['data-request-failed']
    assert_includes SCRIPT, 'const message = json && json["debug_status"];'
    assert_includes SCRIPT, '$("#tcp-debug").data("requestFailed")'
    assert_includes SCRIPT, %q(` (HTTP ${jqXHR.status})`)
    assert_equal 'Richiesta fallita', I18n.t('tcp_debug_request_failed', locale: :it)
  end
end
