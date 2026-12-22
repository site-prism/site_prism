# frozen_string_literal: true

describe CapybaraPatch do
  let(:driver) do
    klass = Class.new do
      attr_reader :calls

      def initialize = @calls = []

      private

      def execute_cdp(cmd, params = {})
        @calls << [cmd, params]
      end
    end
    klass.prepend(described_class)
    klass.new
  end
  let(:params) { { origin: '*', storageTypes: 'cookies,local_storage' } }
  let(:server) { nil }

  before { allow(Capybara).to receive(:current_session).and_return(instance_double(Capybara::Session, server: server)) }

  context 'when the command is not a wildcard storage clear' do
    it 'passes it straight through' do
      driver.send(:execute_cdp, 'Page.reload', { ignoreCache: true })

      expect(driver.calls).to eq([['Page.reload', { ignoreCache: true }]])
    end
  end

  context 'when capybara is running its own server' do
    let(:server) { instance_double(Capybara::Server, base_url: 'http://127.0.0.1:3000') }

    let(:expected) do
      [
        ['Network.clearBrowserCookies', {}],
        ['Storage.clearDataForOrigin', { origin: 'http://127.0.0.1:3000', storageTypes: 'local_storage' }]
      ]
    end

    it 'clears cookies and the storage for the server origin' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params)

      expect(driver.calls).to eq(expected)
    end
  end

  context 'when capybara is pointed at a remote url' do
    let(:expected) do
      [
        ['Network.clearBrowserCookies', {}],
        ['Storage.clearDataForOrigin', { origin: 'https://example.com:443', storageTypes: 'local_storage' }]
      ]
    end

    before { allow(Capybara).to receive(:app_host).and_return('https://example.com/some/path') }

    it 'clears cookies and the storage for the app_host origin' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params)

      expect(driver.calls).to eq(expected)
    end
  end

  context 'when capybara has both a server and an app_host' do
    let(:server) { instance_double(Capybara::Server, base_url: 'http://127.0.0.1:3000') }
    let(:expected) do
      [
        ['Network.clearBrowserCookies', {}],
        ['Storage.clearDataForOrigin', { origin: 'https://example.com:443', storageTypes: 'local_storage' }]
      ]
    end

    before { allow(Capybara).to receive(:app_host).and_return('https://example.com') }

    it 'prefers the app_host origin, as capybara does when visiting' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params)

      expect(driver.calls).to eq(expected)
    end
  end

  context 'when the app_host is a file url' do
    before { allow(Capybara).to receive(:app_host).and_return('file:///home/user/test_site') }

    it 'only clears cookies, as a file url has no storage origin' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params)

      expect(driver.calls).to eq([['Network.clearBrowserCookies', {}]])
    end
  end

  context 'when there is no server and no app_host' do
    before { allow(Capybara).to receive(:app_host).and_return(nil) }

    it 'only clears cookies' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params)

      expect(driver.calls).to eq([['Network.clearBrowserCookies', {}]])
    end
  end

  context 'when only cookies are requested' do
    let(:server) { instance_double(Capybara::Server, base_url: 'http://127.0.0.1:3000') }

    it 'does not clear any other storage' do
      driver.send(:execute_cdp, 'Storage.clearDataForOrigin', params.merge(storageTypes: 'cookies'))

      expect(driver.calls).to eq([['Network.clearBrowserCookies', {}]])
    end
  end
end
