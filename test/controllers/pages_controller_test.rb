require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "lists projects and AI research" do
    get_home

    assert_response :success
    assert_select "h2", "Projects"
    assert_select "h2", "AI Research"
    assert_select "a[href=?]", "https://homeschooltools.net"
    assert_select "a[href=?]", "https://github.com/gentschev/ai-village-memory-study"
    assert_select "a[href=?]", "https://github.com/gentschev/wildchat-personas"
  end

  test "sends a usable script nonce on a first visit" do
    get_home

    nonce = response.headers["Content-Security-Policy"][/'nonce-([^']*)'/, 1]
    assert nonce.present?, "CSP nonce is blank, so browsers will block all JavaScript"
    assert_select "script[type=importmap][nonce=?]", nonce
  end

  test "does not expose a WebSocket endpoint" do
    get "/cable", headers: { "Connection" => "Upgrade", "Upgrade" => "websocket" }

    assert_response :not_found
    assert_nil Rails.application.config.action_cable.mount_path
  end

  private

  # Keep the page's two API clients off the network.
  def get_home
    without_network(SubstackFeed, :recent_posts) do
      without_network(GithubContributions, :for_user) { get root_path }
    end
  end

  def without_network(klass, method_name)
    original = klass.method(method_name)
    klass.define_singleton_method(method_name) { |*, **| [] }
    yield
  ensure
    klass.define_singleton_method(method_name, original)
  end
end
