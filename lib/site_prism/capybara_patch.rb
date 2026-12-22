# frozen_string_literal: true

# TODO: LH -> This patch will not be needed once capybara make a release with the fix below
# See: https://github.com/teamcapybara/capybara/issues/2879 for the request for a release with the fix
#
module CapybaraPatch
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies')
    return unless params[:storageTypes].include?('local_storage')

    origin = resolve_storage_origin
    return unless origin

    super(cmd, { origin: origin, storageTypes: 'local_storage' })
  end

  def resolve_storage_origin
    uri = URI.parse(Capybara.app_host)
    "#{uri.scheme}://#{uri.host}:#{uri.port}"
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraPatch)
