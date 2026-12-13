# frozen_string_literal: true

require 'test_helper'
require_relative '../support/rails_admin_request_tables'

# The tcp_debug page (non-XHR GET) and its script. The Dummy app runs no browser: the page is
# rendered here, and the script's contract with it is read from the file.
class TcpDebugPageTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActionCable::TestHelper

  SCRIPT = File.read(File.expand_path('../../app/assets/javascripts/main_tcp_debug.js', __dir__))

  # The Dummy app has no asset pipeline: RailsAdmin's :webpack source only writes plain tags.
  setup do
    @asset_source = RailsAdmin.config.asset_source
    RailsAdmin.config.asset_source = :webpack
    sign_in User.create!(email: 'admin@example.com', password: 'Sup3r$ecret', password_confirmation: 'Sup3r$ecret',
                         admin: true)
  end

  teardown do
    RailsAdmin.config.asset_source = @asset_source
    I18n.locale = I18n.default_locale # rubocop:disable Rails/I18nLocaleAssignment
  end

  def console
    get rails_admin.tcp_debug_path
    assert_response :ok
    Nokogiri::HTML(response.body).at_css('#tcp-debug')
  end

  # TCP-021 (#7): the URL comes from the page, not from a literal string in a plain .js file.
  test 'TCP-021 the page carries the action URL and the script requests it' do
    assert_equal '/app/tcp_debug', console['data-url']
    assert_includes SCRIPT, '$.get($("#tcp-debug").data("url"), {'
    assert_not_includes SCRIPT, '#{'
  end

  # TCP-022 (#8): the message echoes what the admin typed, so it is never parsed as HTML.
  test 'TCP-022 the script writes the answer as text, never as HTML' do
    assert_includes SCRIPT, '$("#response").text(message)'
    assert_no_match(/\.html\(/, SCRIPT)
  end

  # TCP-023 (#9): an answer without debug_status shows a translated "request failed" and the status.
  test 'TCP-023 the page carries the request-failed text and the script shows it with the HTTP status' do
    assert_equal 'Request failed', console['data-request-failed']
    assert_includes SCRIPT, 'const message = json && json["debug_status"];'
    assert_includes SCRIPT, '$("#tcp-debug").data("requestFailed")'
    assert_includes SCRIPT, '` (HTTP ${jqXHR.status})`'
    assert_equal 'Richiesta fallita', I18n.t('tcp_debug_request_failed', locale: :it)
  end

  test 'TCP-005 a non-XHR GET renders the form and runs nothing' do
    assert_no_broadcasts('tcp_debug') do
      get rails_admin.tcp_debug_path, params: { test: 'ping', host: '127.0.0.1' }
    end

    assert_response :ok
    assert_equal 'text/html', response.media_type
    assert Nokogiri::HTML(response.body).at_css('#tcp-debug #ping')
  end

  test 'TCP-020 the form' do
    page = console

    assert_equal 'Host', page.at_css('#telnet-host')['placeholder']
    assert_equal 'Port', page.at_css('#telnet-port')['placeholder']
    assert_equal 'Host', page.at_css('#ping-host')['placeholder']
    assert_equal 'Run the test', page.at_css('button#telnet').text
    assert_equal 'Run the test', page.at_css('button#ping').text
    assert_equal ['TCP Port Test', 'Ping an address'], page.css('.input-group-text').map(&:text)
    assert_equal '', page.at_css('#response').text.strip
    assert page.at_css('.loader')
  end

  test 'TCP-025 the texts exist in English and Italian, top-level' do
    keys = %w[tcp_debug_telnet_ko tcp_debug_telnet_ok tcp_debug_ping_ko tcp_debug_ping_ok tcp_debug_request_failed
              tcp_debug_host_required ping_address tcp_address_and_port test_it invalid_test
              admin.actions.tcp_debug.breadcrumb admin.actions.tcp_debug.menu admin.actions.tcp_debug.title]
    %i[en it].each do |locale|
      keys.each { |key| assert I18n.exists?(key, locale), "#{locale}.#{key}" }
    end
    assert_equal "L'indirizzo di rete h ha risposto correttamente al ping.",
                 I18n.t('tcp_debug_ping_ok', host: 'h', locale: :it)
  end
end
