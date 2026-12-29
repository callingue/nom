require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class FamiliesTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @user = User.create!(telegram_id: 4_000_000_010, first_name: "Анна")
      @previous_bot_username = ENV["TELEGRAM_BOT_USERNAME"]
      @previous_app_short_name = ENV["TELEGRAM_MINI_APP_SHORT_NAME"]
      ENV["TELEGRAM_BOT_USERNAME"] = "family_food_bot"
      ENV["TELEGRAM_MINI_APP_SHORT_NAME"] = "nom"
    end

    teardown do
      ENV["TELEGRAM_BOT_USERNAME"] = @previous_bot_username
      ENV["TELEGRAM_MINI_APP_SHORT_NAME"] = @previous_app_short_name
    end

    test "lists only the current user's families with their membership roles" do
      first_family = Family.create!(name: "Первая семья", invite_code: "families-test-first")
      second_family = Family.create!(name: "Вторая семья", invite_code: "families-test-second")
      other_family = Family.create!(name: "Другая семья", invite_code: "families-test-other")
      other_user = User.create!(telegram_id: 4_000_000_011, first_name: "Иван")
      @user.family_members.create!(family: first_family, role: :chef)
      @user.family_members.create!(family: second_family, role: :member)
      other_user.family_members.create!(family: other_family, role: :admin)

      get api_families_path, headers: authorization_header(@user.telegram_id)

      assert_response :ok
      assert_equal(
        { "families" => [
          { "id" => first_family.id, "name" => first_family.name, "role" => "chef" },
          { "id" => second_family.id, "name" => second_family.name, "role" => "member" }
        ] },
        response.parsed_body
      )
    end

    test "returns an empty list for a user without memberships" do
      get api_families_path, headers: authorization_header(@user.telegram_id)

      assert_response :ok
      assert_equal({ "families" => [] }, response.parsed_body)
    end

    test "requires Telegram authentication" do
      get api_families_path

      assert_response :unauthorized
    end

    test "creates the family, makes the authenticated user its admin, and returns a Telegram link" do
      assert_difference [ "Family.count", "FamilyMember.count" ], 1 do
        post api_families_path, params: { name: "  Моя семья  ", role: "member", invite_code: "supplied" },
          headers: authorization_header(@user.telegram_id), as: :json
      end

      assert_response :created
      payload = response.parsed_body.fetch("family")
      family = Family.find(payload.fetch("id"))
      assert_equal "Моя семья", family.name
      assert family.family_members.find_by!(user: @user).admin?
      assert_match(/\A[a-zA-Z0-9_-]{24}\z/, family.invite_code)
      assert_equal family.invite_code, payload.fetch("invite_code")
      assert_equal "https://t.me/family_food_bot/nom?startapp=#{family.invite_code}", payload.fetch("invite_url")

      get api_families_path, headers: authorization_header(@user.telegram_id)
      assert_response :ok
      assert_equal payload, response.parsed_body.fetch("families").sole
    end

    test "returns the main Mini App link with no short name configured" do
      ENV.delete("TELEGRAM_MINI_APP_SHORT_NAME")

      post api_families_path, params: { name: "Моя семья" }, headers: authorization_header(@user.telegram_id), as: :json

      assert_response :created
      payload = response.parsed_body.fetch("family")
      assert_equal "https://t.me/family_food_bot?startapp=#{payload.fetch("invite_code")}", payload.fetch("invite_url")
    end

    test "returns the invitation code when a bot username is not configured" do
      ENV.delete("TELEGRAM_BOT_USERNAME")

      post api_families_path, params: { name: "Моя семья" }, headers: authorization_header(@user.telegram_id), as: :json

      assert_response :created
      payload = response.parsed_body.fetch("family")
      assert_equal 24, payload.fetch("invite_code").length
      assert_nil payload.fetch("invite_url")
    end

    test "does not create families or memberships for rejected requests" do
      assert_no_difference [ "Family.count", "FamilyMember.count" ] do
        post api_families_path, params: { name: "Моя семья" }, as: :json
        assert_response :unauthorized

        post api_families_path, params: { name: " " }, headers: authorization_header(@user.telegram_id), as: :json
        assert_response 422
        assert_equal "invalid_family_name", response.parsed_body.dig("error", "code")
      end
    end
  end
end
