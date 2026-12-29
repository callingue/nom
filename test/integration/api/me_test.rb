require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class MeTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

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
      assert_equal "no-store", response.headers["Cache-Control"]
    end

    test "rejects a different authorization scheme" do
      get api_me_path, headers: { "Authorization" => "Bearer token" }

      assert_response :unauthorized
    end

    test "rejects a request signed with a different token" do
      get api_me_path, headers: authorization_header(4_000_000_001, token: "123456:other-token")

      assert_response :unauthorized
    end

    test "returns not found for a verified Telegram user without a local profile" do
      get api_me_path, headers: authorization_header(4_000_000_002)

      assert_response :not_found
    end
  end
end
