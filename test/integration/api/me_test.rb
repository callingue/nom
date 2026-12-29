require "test_helper"
require "openssl"
require "uri"

module Api
  class MeTest < ActionDispatch::IntegrationTest
    self.fixture_table_names = []

    BOT_TOKEN = "123456:test-token"

    setup do
      @previous_bot_token = ENV["TELEGRAM_BOT_TOKEN"]
      ENV["TELEGRAM_BOT_TOKEN"] = BOT_TOKEN
    end

    teardown do
      ENV["TELEGRAM_BOT_TOKEN"] = @previous_bot_token
    end

    test "returns the profile for a verified Telegram user" do
      user = User.create!(telegram_id: 4_000_000_001, first_name: "Анна", username: "anna")

      get api_me_path, headers: authorization_header(user.telegram_id)

      assert_response :ok
      assert_equal "no-store", response.headers["Cache-Control"]
      assert_equal(
        { "id" => user.id, "telegram_id" => user.telegram_id, "first_name" => "Анна",
          "username" => "anna", "avatar_url" => nil },
        response.parsed_body
      )
    end

    test "rejects a request without authorization" do
      get api_me_path

      assert_response :unauthorized
      assert_equal "tma", response.headers["WWW-Authenticate"]
    end

    test "rejects a request signed with a different token" do
      get api_me_path, headers: authorization_header(4_000_000_001, token: "123456:other-token")

      assert_response :unauthorized
    end

    test "returns not found for a verified Telegram user without a local profile" do
      get api_me_path, headers: authorization_header(4_000_000_002)

      assert_response :not_found
    end

    private

    def authorization_header(telegram_id, token: BOT_TOKEN)
      fields = { "auth_date" => Time.current.to_i.to_s, "user" => { id: telegram_id }.to_json }
      check_string = fields.sort.map { |key, value| "#{key}=#{value}" }.join("\n")
      secret_key = OpenSSL::HMAC.digest("SHA256", "WebAppData", token)
      fields["hash"] = OpenSSL::HMAC.hexdigest("SHA256", secret_key, check_string)

      { "Authorization" => "tma #{URI.encode_www_form(fields)}" }
    end
  end
end
