require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class RegistrationsTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    TELEGRAM_ID = 4_000_000_080

    test "first login creates the local profile from authenticated Telegram data" do
      headers = authorization_header(
        TELEGRAM_ID, user_attributes: { first_name: "Анна", username: "anna", photo_url: "https://example.test/anna.jpg" }
      )

      assert_difference "User.count", 1 do
        post api_telegram_login_path, params: { telegram_id: 1, first_name: "Подмена" }, headers: headers, as: :json
      end

      assert_response :ok
      profile = response.parsed_body
      assert_equal User.find_by!(telegram_id: TELEGRAM_ID).id, profile.fetch("id")
      assert_equal [ TELEGRAM_ID, "Анна", "anna", "https://example.test/anna.jpg" ],
        profile.values_at("telegram_id", "first_name", "username", "avatar_url")

      get api_me_path, headers: authorization_header(TELEGRAM_ID)
      assert_response :ok
      assert_equal profile, response.parsed_body
    end

    test "repeated login returns the same saved profile without creating another user" do
      post api_telegram_login_path, headers: authorization_header(TELEGRAM_ID, user_attributes: { first_name: "Анна" })
      assert_response :ok
      first_profile = response.parsed_body

      assert_no_difference "User.count" do
        post api_telegram_login_path,
          headers: authorization_header(TELEGRAM_ID, user_attributes: { first_name: "Другое имя" })
      end

      assert_response :ok
      assert_equal first_profile, response.parsed_body
    end

    test "invalid Telegram authentication cannot create a profile" do
      assert_no_difference "User.count" do
        post api_telegram_login_path, headers: authorization_header(
          TELEGRAM_ID, token: "123456:other-token", user_attributes: { first_name: "Анна" }
        )
      end

      assert_response :unauthorized
    end

    test "requires a valid first name when creating a profile" do
      assert_no_difference "User.count" do
        post api_telegram_login_path, headers: authorization_header(TELEGRAM_ID, user_attributes: { first_name: " " })
      end

      assert_response 422
      assert_equal "invalid_telegram_profile", response.parsed_body.dig("error", "code")
    end
  end
end
