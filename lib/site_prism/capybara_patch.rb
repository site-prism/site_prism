# frozen_string_literal: true

# TODO: LH -> This patch will not be needed once capybara make a release with the fix below
# See: https://github.com/teamcapybara/capybara/issues/2879 for the request for a release with the fix
#
module CapybaraPatch
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    types = params[:storageTypes].to_s.split(',')
    super('Network.clearBrowserCookies') if types.delete('cookies')

    origin = storage_origin
    super(cmd, params.merge(origin: origin, storageTypes: types.join(','))) if origin && types.any?
  end

  def storage_origin
    return Capybara.current_session.server&.base_url unless Capybara.app_host

    uri = URI.parse(Capybara.app_host)
    "#{uri.scheme}://#{uri.host}:#{uri.port}" unless uri.host.to_s.empty?
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraPatch)
